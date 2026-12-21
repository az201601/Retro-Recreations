#!/usr/bin/env python3
"""Extract the first AREA/ROUND introduction from the supplied NES ROM.

Requires Pillow and the XRGB8888 FCEUX core built by install.sh.
This replaces files in assets/area_intro/.
"""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'assets/area_intro'


def black_transparent(image):
    image = image.convert('RGBA')
    pixels = bytearray(image.tobytes())
    for i in range(0, len(pixels), 4):
        if pixels[i:i+3] == b'\0\0\0':
            pixels[i+3] = 0
    return Image.frombytes('RGBA', image.size, bytes(pixels))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    if not args.rom.is_file():
        parser.error('ROM not found')
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='fceux-area-intro-') as tmp:
        tmp = Path(tmp)
        frames = [405, 407, 412, 417, 422]
        subprocess.run([sys.executable, str(ROOT/'tools/fceux/capture.py'), str(args.rom.resolve()),
                        '--frames', str(max(frames)), '--press', 'start:401:401',
                        '--screenshots', ','.join(map(str, frames)), '--out', str(tmp)], check=True)

        def frame(n):
            return Image.open(tmp/f'frame_{n:06}.png').convert('RGB')

        first = frame(405)
        full = frame(407)
        if first.getpixel((0, 0)) != (0, 0, 0) or full.getpixel((0, 0)) != (0, 0, 0):
            raise ValueError('Unexpected screen background')
        full.save(OUTPUT/'area_intro_reference.png')
        black_transparent(first).save(OUTPUT/'spr_area_intro_partial.png')
        base = full.copy()
        base.paste((0, 0, 0), (80, 144, 112, 176))
        black_transparent(base).save(OUTPUT/'spr_area_intro_art.png')
        strip = Image.new('RGBA', (128, 32))
        for i, n in enumerate([407, 412, 417, 422]):
            player = frame(n).crop((80, 144, 112, 176))
            strip.paste(black_transparent(player), (32*i, 0))
        strip.save(OUTPUT/'spr_area_intro_player_strip.png')
    print('Extracted AREA/ROUND intro assets to', OUTPUT)


if __name__ == '__main__':
    main()
