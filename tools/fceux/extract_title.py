#!/usr/bin/env python3
"""Capture title graphics and audio from the supplied NES ROM using FCEUX.

Requires Pillow. The FCEUX Libretro core must be built by install.sh first.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
import wave
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'assets/title'
BG = (36, 24, 142)


def transparent(img):
    img = img.convert('RGBA')
    pixels = bytearray(img.tobytes())
    for i in range(0, len(pixels), 4):
        if tuple(pixels[i:i+3]) == BG:
            pixels[i+3] = 0
    return Image.frombytes('RGBA', img.size, bytes(pixels))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    if not args.rom.is_file():
        parser.error('ROM not found')
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='fceux-title-') as tmp:
        tmp = Path(tmp)
        frames = [245, 250, 255, 260, 270, 275, 280, 285]
        subprocess.run([sys.executable, str(ROOT/'tools/fceux/capture.py'), str(args.rom.resolve()),
                        '--frames', '1560', '--screenshots', ','.join(map(str, frames)),
                        '--wav', '--out', str(tmp)], check=True)
        def frame(n):
            return Image.open(tmp/f'frame_{n:06}.png').convert('RGB')
        frame(285).save(OUTPUT/'title_reference.png')
        main_image = frame(270)
        if main_image.getpixel((0, 0)) != BG:
            raise ValueError('Unexpected FCEUX palette: expected XRGB8888 core and default palette')
        # Score is an independently appearing PPU sprite, not part of the scrolling artwork.
        score = transparent(main_image.crop((144, 21, 160, 29)))
        score.save(OUTPUT/'spr_title_score.png')
        base = main_image.copy()
        base.paste(BG, (16, 64, 48, 96))
        base.paste(BG, (144, 21, 160, 29))
        transparent(base).save(OUTPUT/'spr_title_art.png')
        transition = base.copy()
        transition.paste(BG, (160, 128, 176, 136))
        transparent(transition).save(OUTPUT/'spr_title_art_transition.png')
        # A 4-frame horizontal strip, each cell exactly 32x32, origin (0, 0).
        left = Image.new('RGBA', (128, 32))
        right = Image.new('RGBA', (128, 32))
        for i, n in enumerate([245, 250, 255, 260]):
            dx = 265 - n
            crop = frame(n).crop((16+dx, 64, 48+dx, 96))
            left.paste(transparent(crop), (32*i, 0))
        for i, n in enumerate([285, 270, 275, 280]):
            crop = frame(n).crop((16, 64, 48, 96))
            right.paste(transparent(crop), (32*i, 0))
        left.save(OUTPUT/'spr_title_walk_left_strip.png')
        right.save(OUTPUT/'spr_title_walk_right_strip.png')
        with wave.open(str(tmp/'capture.wav'), 'rb') as src:
            if src.getnchannels() != 2 or src.getsampwidth() != 2 or src.getframerate() != 44100:
                raise ValueError('Unexpected sound format')
            stereo = src.readframes(25 * 44100)
        # The FCEUX NES output is dual-mono; verify before discarding a channel.
        mono = bytearray(len(stereo)//2)
        for i in range(0, len(stereo), 4):
            if stereo[i:i+2] != stereo[i+2:i+4]:
                raise ValueError('Expected dual-mono sound')
            mono[i//2:i//2+2] = stereo[i:i+2]
        with wave.open(str(OUTPUT/'snd_title.wav'), 'wb') as dst:
            dst.setnchannels(1)
            dst.setsampwidth(2)
            dst.setframerate(44100)
            dst.writeframes(mono)
    print('Extracted title assets to', OUTPUT)

if __name__ == '__main__':
    main()
