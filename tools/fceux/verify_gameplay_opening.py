#!/usr/bin/env python3
"""Compare the opening background and isolated poses with headless FCEUX.

This validates image composition, not GameMaker execution or movement physics.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT/'assets/gameplay_opening'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    if not args.rom.is_file():
        parser.error('ROM not found')
    bg = Image.open(ASSETS/'spr_opening_background.png').convert('RGBA')
    hud = Image.open(ASSETS/'spr_opening_hud.png').convert('RGBA')
    egg = Image.open(ASSETS/'spr_opening_egg.png').convert('RGBA')
    idle = Image.open(ASSETS/'spr_opening_idle_strip.png').convert('RGBA')
    jump = Image.open(ASSETS/'spr_opening_jump.png').convert('RGBA')
    walks = {name: Image.open(ASSETS/f'spr_opening_walk_{name}_strip.png').convert('RGBA') for name in ('left', 'right')}
    walk_positions = {'right': {571:72, 576:73, 581:78, 586:84},
                      'left': {581:71, 586:66, 591:65, 596:56}}
    with tempfile.TemporaryDirectory(prefix='fceux-opening-check-') as temp:
        temp = Path(temp)
        for run, frames, extra in [('idle',[556,557,558,566,567,575,576],[]),
                                   ('jump',list(range(581,613)),['--press','a:580:580']),
                                   ('right',list(walk_positions['right']),['--press','right:570:600']),
                                   ('left',list(walk_positions['left']),['--press','left:580:600'])]:
            out = temp/run
            subprocess.run([sys.executable, str(ROOT/'tools/fceux/capture.py'), str(args.rom.resolve()),
                            '--frames', str(max(frames)), '--screenshots', ','.join(map(str, frames)),
                            '--press', 'start:401:401', *extra, '--out', str(out)], check=True)
            for n in frames:
                composed = Image.new('RGBA',(256,240))
                composed.alpha_composite(bg,(0,0)); composed.alpha_composite(bg,(128,0))
                if n >= 558:
                    composed.alpha_composite(hud,(0,0)); composed.alpha_composite(egg,(8,152))
                    if run == 'jump':
                        offsets = [-4,-8,-12,-15,-18,-21,-23,-25,-27,-29,-31,-32,-33,-34,-34,-34,-34,-34,-34,-33,-32,-31,-29,-27,-25,-23,-21,-18,-15,-12,-8,-4]
                        composed.alpha_composite(jump,(72,137+offsets[n-581]))
                    elif run in walk_positions:
                        pose = list(walk_positions[run]).index(n)
                        composed.alpha_composite(walks[run].crop((pose*32,0,pose*32+32,32)),(walk_positions[run][n],137))
                    else:
                        pose = ((n-558)//9)%2
                        composed.alpha_composite(idle.crop((pose*32,0,pose*32+32,32)),(72,137))
                reference = Image.open(out/f'frame_{n:06}.png').convert('RGB')
                diff = ImageChops.difference(composed.convert('RGB'), reference)
                if diff.getbbox():
                    raise AssertionError(f'{run} frame {n} differs at {diff.getbbox()}')
        print('Gameplay opening: 7 static/idle, 32 stationary jump, and 8 walking-pose frames match FCEUX pixel-for-pixel')
        print('Movement physics, scrolling, sound and GML execution are not verified by this test')


if __name__ == '__main__':
    main()
