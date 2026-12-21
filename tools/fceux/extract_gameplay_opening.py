#!/usr/bin/env python3
"""Capture the first gameplay scene and its opening player poses from FCEUX.

Requires Pillow and the locally built XRGB8888 FCEUX core. Overwrites files
in assets/gameplay_opening. This deliberately extracts only the opening slice.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/gameplay_opening'
PLAYER_PALETTE = {(255, 117, 97), (166, 0, 0), (255, 255, 255), (0, 150, 0)}


def difference_overlay(frame, background, box):
    foreground = frame.crop(box).convert('RGBA')
    diff = ImageChops.difference(frame.crop(box), background.crop(box)).convert('RGB')
    alpha = diff.convert('L').point(lambda pixel: 255 if pixel else 0)
    foreground.putalpha(alpha)
    return foreground


def player(frame, x, y):
    img = frame.crop((x, y, x + 32, y + 32)).convert('RGBA')
    px = img.load()
    for yy in range(32):
        for xx in range(32):
            rgba = px[xx, yy]
            if rgba[:3] not in PLAYER_PALETTE:
                px[xx, yy] = (*rgba[:3], 0)
    return img


def capture(rom, out, screenshots, presses):
    cmd = [sys.executable, str(ROOT/'tools/fceux/capture.py'), str(rom.resolve()),
           '--frames', str(max(screenshots)), '--screenshots', ','.join(map(str, screenshots)),
           '--press', 'start:401:401', '--out', str(out)]
    for press in presses:
        cmd.extend(['--press', press])
    subprocess.run(cmd, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    if not args.rom.is_file():
        parser.error('ROM not found')
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='fceux-gameplay-') as tmp:
        tmp = Path(tmp)
        capture(args.rom, tmp/'idle', [556, 558, 567], [])
        capture(args.rom, tmp/'right', [571, 576, 581, 586], ['right:570:600'])
        capture(args.rom, tmp/'left', [581, 586, 591, 596], ['left:580:600'])
        capture(args.rom, tmp/'jump', [581], ['a:580:580'])
        def frame(run, n):
            return Image.open(tmp/run/f'frame_{n:06}.png').convert('RGB')
        bg = frame('idle', 556)
        if bg.size != (256, 240) or bg.crop((0, 0, 128, 240)).tobytes() != bg.crop((128, 0, 256, 240)).tobytes():
            raise ValueError('Unexpected opening background or palette')
        bg.crop((0, 0, 128, 240)).save(OUT/'spr_opening_background.png')
        initial = frame('idle', 558)
        initial.save(OUT/'gameplay_opening_reference.png')
        difference_overlay(initial, bg, (0, 0, 256, 56)).save(OUT/'spr_opening_hud.png')
        difference_overlay(initial, bg, (8, 152, 24, 169)).save(OUT/'spr_opening_egg.png')
        idle = Image.new('RGBA', (64, 32))
        for i, n in enumerate((558, 567)):
            idle.paste(player(frame('idle', n), 72, 137), (32*i, 0))
        idle.save(OUT/'spr_opening_idle_strip.png')
        for run, poses in [('right', [(571,72),(576,73),(581,78),(586,84)]),
                           ('left', [(581,71),(586,66),(591,65),(596,56)])]:
            strip = Image.new('RGBA', (128, 32))
            for i, (n, x) in enumerate(poses):
                strip.paste(player(frame(run,n), x, 137), (32*i, 0))
            strip.save(OUT/f'spr_opening_walk_{run}_strip.png')
        player(frame('jump', 581), 72, 133).save(OUT/'spr_opening_jump.png')
    print('Extracted first gameplay opening assets to', OUT)


if __name__ == '__main__':
    main()
