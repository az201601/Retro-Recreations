#!/usr/bin/env python3
"""Validate a CHR-ROM decode by matching it against the 103 known title tiles.

The title tiles were extracted from the frame (round-trip exact), so they are
ground truth. We decode the CHR-ROM at several candidate offsets and with 8
decode variants, then count how many of the 103 title-tile SHAPES (ink vs bg)
appear among the 512 decoded CHR tiles. The (offset, variant) with the most
matches is the correct decode.
"""
import json
import numpy as np
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ROM = ROOT / "Super Mario Bros. (Japan, USA).nes"
A = ROOT / "assets/title"


def decode(chr_bytes, swap, xflip, yflip):
    n = len(chr_bytes) // 16
    tiles = np.zeros((n, 8, 8), dtype=np.int32)
    for t in range(n):
        b = chr_bytes[t * 16:t * 16 + 16]
        p0 = b[0:8]; p1 = b[8:16]
        for y in range(8):
            yy = 7 - y if yflip else y
            for x in range(8):
                xx = 7 - x if xflip else x
                bit = 7 - xx
                a = (p0[y] >> bit) & 1
                c = (p1[y] >> bit) & 1
                tiles[t, yy, x] = (c << 1) | a if swap else (a | (c << 1))
    return tiles


def main():
    d = ROM.read_bytes()
    # Known-correct title tiles: palette indices; background is palette index 4.
    tiles_pal = [np.array(t, dtype=np.int32).reshape(8, 8) for t in json.load(open(A / "tiles.json"))]
    bg_index = 4
    title_shapes = [np.zeros((8, 8), dtype=bool)]
    for t in tiles_pal:
        title_shapes.append((t != bg_index))  # ink where not background
    title_shapes = np.array(title_shapes)  # (104, 8, 8)

    offsets = [16 + 2 * 16384, 16 + 16384, 16 + 16384 + 512, 16, 16 + 512]
    best = None
    for off in offsets:
        if off + 8192 > len(d):
            continue
        window = d[off:off + 8192]
        for swap, xflip, yflip in [(s, x, y) for s in (False, True) for x in (False, True) for y in (False, True)]:
            chrt = decode(window, swap, xflip, yflip)
            chr_shapes = (chrt != 0)  # ink where color index != 0
            # For each title shape, is it present among chr shapes?
            matched = 0
            for ts in title_shapes:
                # compare as tuples of bytes
                present = any(np.array_equal(ts, chr_shapes[k]) for k in range(chr_shapes.shape[0]))
                if present:
                    matched += 1
            if best is None or matched > best[0]:
                best = (matched, off, swap, xflip, yflip)
    print(f"Best decode: {best[0]}/104 title tiles matched")
    print(f"  offset={best[1]} swap={best[2]} xflip={best[3]} yflip={best[4]}")
    if best[0] > 90:
        np.save("/tmp/chr_best.npy",
                decode(d[best[1]:best[1] + 8192], best[2], best[3], best[4]))
        print("  saved /tmp/chr_best.npy")


if __name__ == "__main__":
    main()
