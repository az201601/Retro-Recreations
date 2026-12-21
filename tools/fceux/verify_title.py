#!/usr/bin/env python3
"""Compare the original title assets and a Python timing model against FCEUX.

This does not execute GML and is not a replacement for testing in GameMaker.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT/'assets/title'
BG = (36, 24, 142, 255)

def verify(rom, name, samples, input_frame=None, button='start'):
    with tempfile.TemporaryDirectory(prefix='title-verify-') as tmp:
        out = Path(tmp)
        cmd = [sys.executable, str(ROOT/'tools/fceux/capture.py'), str(rom),
               '--frames', str(max(samples)), '--screenshots', ','.join(map(str,samples)), '--out', str(out)]
        if input_frame is not None:
            cmd += ['--press', f'{button}:{input_frame}:{input_frame}']
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
        art = Image.open(ASSETS/'original/spr_title_art.png').convert('RGBA')
        transition_art = Image.open(ASSETS/'original/spr_title_art_transition.png').convert('RGBA')
        score = Image.open(ASSETS/'spr_title_score.png').convert('RGBA')
        left = Image.open(ASSETS/'spr_title_walk_left_strip.png').convert('RGBA')
        right = Image.open(ASSETS/'spr_title_walk_right_strip.png').convert('RGBA')
        arrived = False
        arrival = 265
        x = 265
        idle = 0
        phase = 0
        transition = 0
        queued = None
        for frame in range(1,max(samples)+1):
            if phase == 0:
                action, queued = queued, None
                if not arrived:
                    x = max(0, 265-frame)
                    if x == 0:
                        arrived = True; arrival = frame; idle = 0
                if action:
                    if not arrived:
                        arrived = True; arrival = frame; x = 0; idle = 0
                    elif action == 'start':
                        phase = 1; transition = frame
                    else:
                        idle = 0
                elif arrived and frame > arrival:
                    idle += 1
                    if idle >= 2048:
                        phase = 1; transition = frame
                if phase == 0 and frame >= 8 and frame == input_frame:
                    queued = button
            elif phase == 1 and frame - transition >= 2:
                phase = 2
            if frame not in samples:
                continue
            bg = (117,117,117,255) if frame < 8 else BG
            if phase != 0:
                bg = (0,0,0,255)
            actual = Image.new('RGBA', (256,240), bg)
            if frame >= 8 and phase != 2:
                actual.alpha_composite(art if phase == 0 else transition_art, (x if phase == 0 else 0,0))
                if phase == 1 and frame == transition:
                    actual.alpha_composite(score,(144,21))
                elif phase == 1:
                    pass
                else:
                    if arrived:
                        i = ((frame-arrival)//5)%4
                        strip = right
                    else:
                        i = ((frame-245)//5)%4
                        strip = left
                    actual.alpha_composite(strip.crop((32*i,0,32*i+32,32)),(x+16,64))
                    if arrived and frame > arrival:
                        actual.alpha_composite(score,(144,21))
            expected = Image.open(out/f'frame_{frame:06}.png').convert('RGB')
            diff = ImageChops.difference(actual.convert('RGB'), expected)
            # FCEUX's temporary "Power on" OSD uses wall time, not NES pixels.
            ImageDraw.Draw(diff).rectangle((0,216,47,239), fill=(0,0,0))
            if diff.getbbox():
                raise AssertionError(f'{name}, frame {frame}: image differs in {diff.getbbox()}')
        print(f'{name}: {len(samples)} sampled frames match FCEUX (except OSD)')

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom', type=Path)
    args = p.parse_args()
    rom = args.rom.resolve()
    if not rom.is_file(): p.error('ROM not found')
    verify(rom, 'natural intro + idle', [1,7,8,33,38,53,98,153,198,228,240,245,250,255,260,264,265,266,270,275,280,285,400,2310,2311,2312,2313,2314,2315])
    verify(rom, 'skip intro', [33,38,40,41,42,43,46,51,56,265,266,400,2088,2089,2090,2091], 40)
    verify(rom, 'start game', [400,401,402,403,404], 401)
    verify(rom, 'select resets attract timer', [1999,2000,2001,2002,2313,4048,4049,4050,4051], 2000, 'select')

if __name__ == '__main__': main()
