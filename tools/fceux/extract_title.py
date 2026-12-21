#!/usr/bin/env python3
"""Capture the title and build a fan-project title from the supplied NES ROM.

Requires Pillow and the XRGB8888 FCEUX core built by install.sh. Replaces
assets/title/ including the original reference images in its original/ folder.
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
INK = {0: BG, 1: (231, 0, 89), 3: (255, 255, 255)}
FIRST_FONT_TILE = 2017  # A-Z, the original 8x8 title text font in CHR ROM
HUDSON_BOX = (40, 32, 104, 40)
TRADEMARK_BOX = (224, 40, 240, 48)
CREDITS_BOX = (0, 184, 256, 224)
SUBTITLE_Y = 104
FAN_LINE_Y = 192
FAN_BY_LINE_Y = 208


def transparent(img):
    img = img.convert('RGBA')
    pixels = bytearray(img.tobytes())
    for i in range(0, len(pixels), 4):
        if tuple(pixels[i:i+3]) == BG:
            pixels[i+3] = 0
    return Image.frombytes('RGBA', img.size, bytes(pixels))


def read_font(rom_path):
    rom = rom_path.read_bytes()
    if len(rom) < 16 or rom[:4] != b'NES\x1a' or (rom[7] & 0x0c) == 0x08:
        raise ValueError('Expected an iNES 1.0 ROM with CHR ROM')
    offset = 16 + (512 if rom[6] & 4 else 0) + rom[4] * 16384
    chr_size = rom[5] * 8192
    if chr_size < (FIRST_FONT_TILE + 26) * 16 or len(rom) < offset + chr_size:
        raise ValueError('ROM does not contain the expected title font')
    chr_data = rom[offset:offset + chr_size]
    glyphs = {}
    for number in range(26):
        start = (FIRST_FONT_TILE + number) * 16
        data = chr_data[start:start + 16]
        glyph = Image.new('RGB', (8, 8), BG)
        for y in range(8):
            for x in range(8):
                pixel = ((data[y] >> (7-x)) & 1) | (((data[y+8] >> (7-x)) & 1) << 1)
                if pixel not in INK:
                    raise ValueError('Unexpected palette index in ROM title font')
                glyph.putpixel((x, y), INK[pixel])
        glyphs[chr(ord('A') + number)] = glyph
    return glyphs


def check_font(glyphs, screenshot):
    # Compare several ROM tiles with the original FCEUX-rendered title.
    for char, x, y in [('A', 48, 184), ('R', 152, 216), ('P', 88, 152), ('I', 88, 200)]:
        if glyphs[char].tobytes() != screenshot.crop((x, y, x+8, y+8)).tobytes():
            raise ValueError('ROM title font/palette does not match the FCEUX title capture')


def validate_line(value):
    value = value.upper()
    if not value.strip() or len(value) > 32 or any(not ('A' <= c <= 'Z' or c == ' ') for c in value):
        raise argparse.ArgumentTypeError('Use 1-32 characters: letters A-Z and spaces only')
    return value


def customize_title(image, glyphs, subtitle, fan_line, fan_by_line):
    image = image.copy()
    for box in (HUDSON_BOX, TRADEMARK_BOX, CREDITS_BOX):
        image.paste(BG, box)
    for text, y in ((subtitle, SUBTITLE_Y), (fan_line, FAN_LINE_Y), (fan_by_line, FAN_BY_LINE_Y)):
        x = (256 - len(text) * 8) // 2
        for character in text:
            if character != ' ':
                image.paste(glyphs[character], (x, y))
            x += 8
    return image


def make_art(image):
    base = image.copy()
    base.paste(BG, (16, 64, 48, 96))
    base.paste(BG, (144, 21, 160, 29))
    transition = base.copy()
    transition.paste(BG, (160, 128, 176, 136))
    return transparent(base), transparent(transition)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    parser.add_argument('--subtitle', type=validate_line, default='REIMAGINED')
    parser.add_argument('--fan-line', type=validate_line, default='A FAN PROJECT')
    parser.add_argument('--fan-by-line', type=validate_line, default='BY KIWITASTICSTREAMER')
    args = parser.parse_args()
    if not args.rom.is_file():
        parser.error('ROM not found')
    glyphs = read_font(args.rom)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    original_dir = OUTPUT / 'original'
    original_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='fceux-title-') as tmp:
        tmp = Path(tmp)
        frames = [245, 250, 255, 260, 270, 275, 280, 285]
        subprocess.run([sys.executable, str(ROOT/'tools/fceux/capture.py'), str(args.rom.resolve()),
                        '--frames', '1560', '--screenshots', ','.join(map(str, frames)),
                        '--wav', '--out', str(tmp)], check=True)
        def frame(n):
            return Image.open(tmp/f'frame_{n:06}.png').convert('RGB')
        main_image = frame(270)
        if main_image.getpixel((0, 0)) != BG:
            raise ValueError('Unexpected FCEUX palette: expected XRGB8888 core and default palette')
        check_font(glyphs, main_image)
        original_reference = frame(285)
        original_reference.save(original_dir/'title_reference.png')
        customize_title(original_reference, glyphs, args.subtitle, args.fan_line, args.fan_by_line).save(OUTPUT/'title_reference.png')
        score = transparent(main_image.crop((144, 21, 160, 29)))
        score.save(OUTPUT/'spr_title_score.png')
        original_art, original_transition = make_art(main_image)
        original_art.save(original_dir/'spr_title_art.png')
        original_transition.save(original_dir/'spr_title_art_transition.png')
        fan_art, fan_transition = make_art(customize_title(main_image, glyphs, args.subtitle, args.fan_line, args.fan_by_line))
        fan_art.save(OUTPUT/'spr_title_art.png')
        fan_transition.save(OUTPUT/'spr_title_art_transition.png')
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
    print('Extracted original and fan-project title assets to', OUTPUT)

if __name__ == '__main__':
    main()
