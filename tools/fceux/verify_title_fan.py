#!/usr/bin/env python3
"""Verify fan-title edits, ROM font pixels, transparency, and transition art.

This checks the generated assets, not the GameMaker runtime.
"""
import argparse
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT/'assets/title'
BG = (36, 24, 142)
COLOURS = {0: BG, 1: (231, 0, 89), 3: (255, 255, 255)}


def assert_equal(a, b, name):
    if a.size != b.size or a.mode != b.mode or a.tobytes() != b.tobytes():
        raise AssertionError(f'{name} differs from the expected pixels')


def verify(rom, subtitle, fan_line, fan_by_line):
    original = Image.open(ASSETS/'original/title_reference.png').convert('RGB')
    fan = Image.open(ASSETS/'title_reference.png').convert('RGB')
    if original.size != (256, 240) or fan.size != (256, 240):
        raise AssertionError('Unexpected reference size')
    # Edits are intentionally confined to these regions.
    diff = ImageChops.difference(original, fan)
    mask = Image.new('1', diff.size, 0)
    pen = ImageDraw.Draw(mask)
    for box in [(40,32,103,39), (224,40,239,47), (0,184,255,223), (0,104,255,111)]:
        pen.rectangle(box, fill=1)
    diff.paste((0, 0, 0), (0, 0), mask)
    if diff.getbbox():
        raise AssertionError(f'Unexpected changes outside edit regions: {diff.getbbox()}')
    for box in [(40,32,104,40), (224,40,240,48)]:
        expected = Image.new('RGB', (box[2]-box[0], box[3]-box[1]), BG)
        assert_equal(fan.crop(box), expected, 'removed Hudson/trademark text')
    rom_data = rom.read_bytes()
    if rom_data[:4] != b'NES\x1a' or len(rom_data) < 16:
        raise ValueError('Expected iNES ROM')
    chr_offset = 16 + (512 if rom_data[6] & 4 else 0) + rom_data[4]*16384
    for text, y in ((subtitle, 104), (fan_line, 192), (fan_by_line, 208)):
        if not text.strip() or len(text) > 32 or any(not ('A' <= c <= 'Z' or c == ' ') for c in text):
            raise ValueError('Text must consist of 1-32 uppercase letters/spaces')
        x = (256 - 8*len(text)) // 2
        for c in text:
            expected = Image.new('RGB', (8, 8), BG)
            if c != ' ':
                tile = chr_offset + (2017 + ord(c)-ord('A'))*16
                data = rom_data[tile:tile+16]
                if len(data) != 16:
                    raise ValueError('ROM lacks the expected font tile')
                for row in range(8):
                    for col in range(8):
                        low = (data[row] >> (7-col)) & 1
                        high = (data[row+8] >> (7-col)) & 1
                        expected.putpixel((col, row), COLOURS[low | (high << 1)])
            assert_equal(fan.crop((x, y, x+8, y+8)), expected, f'original font glyph {c!r}')
            x += 8
    # No remnants of the credits may remain elsewhere in their former band.
    credits = fan.crop((0,184,256,224))
    expected_credits = Image.new('RGB', (256,40), BG)
    for text, y in ((fan_line, 192), (fan_by_line, 208)):
        line_x = (256-8*len(text))//2
        expected_credits.paste(fan.crop((line_x,y,line_x+8*len(text),y+8)), (line_x,y-184))
    assert_equal(credits, expected_credits, 'copyright/credits band')
    base = fan.copy()
    base.paste(BG, (16,64,48,96))
    base.paste(BG, (144,21,160,29))
    def as_sprite(image):
        pixels = bytearray(image.convert('RGBA').tobytes())
        for i in range(0,len(pixels),4):
            if tuple(pixels[i:i+3]) == BG:
                pixels[i+3] = 0
        return Image.frombytes('RGBA', image.size, bytes(pixels))
    assert_equal(Image.open(ASSETS/'spr_title_art.png').convert('RGBA'), as_sprite(base), 'normal title art')
    base.paste(BG, (160,128,176,136))
    assert_equal(Image.open(ASSETS/'spr_title_art_transition.png').convert('RGBA'), as_sprite(base), 'transition title art')
    print('Fan title: original ROM glyphs, removed text, unchanged logo, and both art variants verified')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    parser.add_argument('--subtitle', default='REIMAGINED')
    parser.add_argument('--fan-line', default='A FAN PROJECT')
    parser.add_argument('--fan-by-line', default='BY KIWITASTICSTREAMER')
    args = parser.parse_args()
    if not args.rom.is_file(): parser.error('ROM not found')
    verify(args.rom, args.subtitle.upper(), args.fan_line.upper(), args.fan_by_line.upper())


if __name__ == '__main__':
    main()
