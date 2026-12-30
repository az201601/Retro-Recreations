#!/usr/bin/env python3
"""Build Scene 1 GMS sprites from a capture_stage1.lua output directory.

Usage:
    python3 process_stage1.py <capture_dir> <output_dir>

The capture must contain frames.log and the numbered PPM files produced by
capture_stage1.lua. No raw captures are needed in the repository.
"""

import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

FONT_CHARS = " !1ACEFGILNOPRSTUW"
SHADES = [(116, 116, 116), (188, 188, 188), (252, 252, 252)]
LINES = [
    ("SCENE 1", 96, 80),
    ("FIRE! WE GOTTA GET", 16, 104),
    ("APRIL OUT !!", 128, 128),
]


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    workdir = Path(sys.argv[1])
    outdir = Path(sys.argv[2])
    outdir.mkdir(parents=True, exist_ok=True)

    frame_to_pos = {}
    a_frame = None
    for line in (workdir / "frames.log").read_text().splitlines():
        match = re.match(r"pos=(\d+) frame=(\d+) tag=", line)
        if match:
            frame_to_pos[int(match.group(2))] = int(match.group(1))
        match = re.match(r"A_PRESS frame=(\d+)", line)
        if match:
            a_frame = int(match.group(1))
    if a_frame is None:
        raise RuntimeError("frames.log has no A_PRESS landmark")

    def frame_image(frame):
        return Image.open(
            workdir / f"f_{frame_to_pos[frame]:04d}.ppm"
        ).convert("RGB")

    # Character-select A+139 is intro frame 0. The city shot is 247 frames;
    # after four black frames, the rooftop shot is 252 frames.
    city_frames = list(range(a_frame + 139, a_frame + 386))
    rooftop_frames = list(range(a_frame + 390, a_frame + 642))

    def write_sheets(prefix, frames):
        for page, start in enumerate(range(0, len(frames), 64)):
            atlas = Image.new("RGB", (2048, 1920), (0, 0, 0))
            for index, frame in enumerate(frames[start:start + 64]):
                atlas.paste(
                    frame_image(frame),
                    ((index % 8) * 256, (index // 8) * 240),
                )
            path = outdir / f"{prefix}_{page}.png"
            atlas.save(path, optimize=True)
            print(f"{path.name}: {len(frames[start:start + 64])} frames")

    write_sheets("spr_stage1_city", city_frames)
    write_sheets("spr_stage1_rooftop", rooftop_frames)

    # A+754 is the first completely white, fully typed text frame. Extract
    # the common 8x8 glyph masks and create dark/light/white atlas rows.
    reference = np.array(frame_image(a_frame + 754))
    masks = {}
    for text, x0, y0 in LINES:
        for index, char in enumerate(text):
            x = x0 + index * 8
            mask = np.any(reference[y0:y0 + 8, x:x + 8] != 0, axis=2)
            if char in masks and not np.array_equal(masks[char], mask):
                raise RuntimeError(f"inconsistent glyph {char!r}")
            masks[char] = mask
    if set(FONT_CHARS) != set(masks):
        raise RuntimeError("font character table does not match the text")

    atlas = Image.new("RGBA", (len(FONT_CHARS) * 8, 24), (0, 0, 0, 0))
    pixels = atlas.load()
    for index, char in enumerate(FONT_CHARS):
        mask = masks[char]
        for row, color in enumerate(SHADES):
            for y in range(8):
                for x in range(8):
                    if mask[y, x]:
                        pixels[index * 8 + x, row * 8 + y] = (*color, 255)
    atlas.save(outdir / "spr_stage1_font.png", optimize=True)
    print("spr_stage1_font.png: 18 glyphs x 3 shades")

    (outdir / "palette_stage1.txt").write_text(
        "FCEUX NES palette used by Scene 1\n"
        "#747474 dark gray (116)\n"
        "#BCBCBC light gray (188)\n"
        "#FCFCFC white (252)\n"
        "#000000 black (0)\n"
    )


if __name__ == "__main__":
    main()
