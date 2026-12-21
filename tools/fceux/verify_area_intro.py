#!/usr/bin/env python3
"""Compare a Python AREA/ROUND timing model and extracted assets to FCEUX.

Requires Pillow. This does not execute GameMaker code.
"""
import argparse
from array import array
from pathlib import Path
import subprocess
import sys
import tempfile
import wave
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT/'assets/area_intro'
FPS = 60.0998265207


def render(local_frame, partial, art, player):
    image = Image.new('RGBA', (256, 240), (0, 0, 0, 255))
    if 1 <= local_frame <= 2:
        image.alpha_composite(partial, (0, 0))
    elif 3 <= local_frame <= 122:
        image.alpha_composite(art, (0, 0))
        subimage = ((local_frame - 3) // 5) % 4
        image.alpha_composite(player.crop((32*subimage, 0, 32*subimage+32, 32)), (80, 144))
    return image.convert('RGB')


def verify(rom, name, start, offsets, button=None, check_audio=False):
    # In the captured power-on sequence a Start press at 401 produces the
    # title/intro handoff black frame at 404, then intro frames 1..151.
    base = start + 3
    samples = [base + offset for offset in offsets]
    with tempfile.TemporaryDirectory(prefix='verify-area-intro-') as tmp:
        out = Path(tmp)
        cmd = [sys.executable, str(ROOT/'tools/fceux/capture.py'), str(rom),
               '--frames', str(max(samples)), '--press', f'start:{start}:{start}',
               '--screenshots', ','.join(map(str, samples)), '--out', str(out)]
        if button:
            cmd += ['--press', f'{button}:{start+29}:{start+29}']
        if check_audio:
            cmd.append('--wav')
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
        partial = Image.open(ASSETS/'spr_area_intro_partial.png').convert('RGBA')
        art = Image.open(ASSETS/'spr_area_intro_art.png').convert('RGBA')
        player = Image.open(ASSETS/'spr_area_intro_player_strip.png').convert('RGBA')
        for offset, absolute in zip(offsets, samples):
            expected = Image.open(out/f'frame_{absolute:06}.png').convert('RGB')
            actual = render(offset, partial, art, player)
            diff = ImageChops.difference(actual, expected)
            if diff.getbbox():
                raise AssertionError(f'{name}, intro frame {offset}: mismatch at {diff.getbbox()}')
        if check_audio:
            with wave.open(str(out/'capture.wav'), 'rb') as wav:
                if wav.getsampwidth() != 2 or wav.getnchannels() != 2 or wav.getframerate() != 44100:
                    raise AssertionError('Unexpected capture audio format')
                # Ignore the decaying title-audio tail and the next screen.
                start_sample = int((base + 26) * 44100 / FPS)
                end_sample = int((base + 145) * 44100 / FPS)
                wav.setpos(start_sample)
                samples_pcm = array('h')
                samples_pcm.frombytes(wav.readframes(end_sample-start_sample))
                if sys.byteorder != 'little':
                    samples_pcm.byteswap()
                if not samples_pcm or max(map(abs, samples_pcm)) > 2:
                    raise AssertionError('Unexpected audio during the quiet intro')
        print(f'{name}: {len(offsets)} frames match' + ('; quiet intro audio verified' if check_audio else ''))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rom', type=Path)
    args = parser.parse_args()
    rom = args.rom.resolve()
    if not rom.is_file():
        parser.error('ROM not found')
    verify(rom, 'all intro frames', 401, list(range(152)), check_audio=True)
    offsets = [0, 1, 2, 3, 4, 7, 8, 12, 17, 18, 22, 23, 42, 62, 102, 121, 122, 123, 124, 150, 151]
    for start in (300, 600):
        verify(rom, f'Start at frame {start}', start, offsets)
    for button in ('start', 'select', 'a', 'b'):
        verify(rom, f'{button} during intro', 401, offsets, button)


if __name__ == '__main__':
    main()
