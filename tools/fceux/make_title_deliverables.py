#!/usr/bin/env python3
"""
Build the transferable SMB title-screen deliverables from the exact extraction:

  1. Copyright-removed nametable + rendered preview
     (rows 21-25 hold the "©1985 NINTENDO" + TM text; blanked to bg).
  2. A starter SMB-style 8x8 font extracted from the title's own menu text
     ("1 PLAYER GAME" / "2 PLAYER GAME") -- glyphs are read straight from the
     frame as ASCII so the mapping is vision-free and verifiable.

Inputs (produced by smb_title.py):
  assets/title/{palette.json, tiles.json, nametable.json}
Outputs:
  assets/title/modified_nametable.json
  assets/title/title_nocopy.png
  assets/title/font_atlas.png
  assets/title/font.json        (char -> tile id, plus glyph pixel data)
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
A = ROOT / "assets/title"
BG_TILE = 0
# Rows that contain the copyright text band ("©1985 NINTENDO" + TM marks).
COPYRIGHT_ROWS = list(range(21, 26))


def main():
    palette = json.load(open(A / "palette.json"))
    tiles = [np.array(t, dtype=np.int32).reshape(8, 8) for t in json.load(open(A / "tiles.json"))]
    nt = np.array(json.load(open(A / "nametable.json")), dtype=int)
    pal = np.array(palette, dtype=np.uint8)
    NR, NC = nt.shape

    # ---- 1. copyright-removed variant ----
    mod = nt.copy()
    for r in COPYRIGHT_ROWS:
        mod[r, :] = BG_TILE
    json.dump(mod.tolist(), open(A / "modified_nametable.json", "w"))
    out = np.zeros((NR * 8, NC * 8, 3), dtype=np.uint8)
    for r in range(NR):
        for c in range(NC):
            out[r * 8:r * 8 + 8, c * 8:c * 8 + 8] = pal[tiles[mod[r, c]]]
    Image.fromarray(out).save(A / "title_nocopy.png")
    print(f"Wrote modified_nametable.json + title_nocopy.png (copyright rows {COPYRIGHT_ROWS} blanked)")

    # ---- 2. starter SMB-style font from the menu text ----
    # Map tiles -> chars using the KNOWN SMB title strings on rows 18 and 20.
    # Each line reads:  [cursor?] 1/2  P L A Y E R  G A M E  (8px mono font)
    # Starter glyphs are read from the live frame (ASCII) and mapped via the
    # known SMB strings "1 PLAYER GAME" / "2 PLAYER GAME" (menu) plus the
    # confidently-read copyright glyphs O, T, C from "©1985 NINTENDO".
    font_map = {'1': 14, '2': 69, 'P': 66, 'L': 7, 'A': 2, 'Y': 67, 'E': 10,
                'R': 3, 'G': 68, 'M': 1, 'O': 5, 'T': 9, 'C': 11, ' ': BG_TILE}
    # sanity: every mapped tile is actually used in the text rows
    text_rows = list(range(15, 26))
    text_tiles = set(int(nt[r, c]) for r in text_rows for c in range(NC) if nt[r, c] != BG_TILE)
    assert set(font_map.values()) - {BG_TILE} <= text_tiles, "font tile not in title text"

    used = sorted({font_map[ch] for ch in font_map if font_map[ch] != BG_TILE})
    cols = int(np.ceil(np.sqrt(len(used))))
    rows = int(np.ceil(len(used) / cols))
    atlas = np.zeros((rows * 8, cols * 8, 3), dtype=np.uint8)
    tile_to_sub = {}
    for i, t in enumerate(used):
        rr, cc = divmod(i, cols)
        atlas[rr * 8:rr * 8 + 8, cc * 8:cc * 8 + 8] = pal[tiles[t]]
        tile_to_sub[t] = i
    Image.fromarray(atlas).save(A / "font_atlas.png")

    font = {
        "tile_size": 8,
        "palette_index_bg": BG_TILE,
        "chars": {ch: {"tile": font_map[ch], "subimage": tile_to_sub.get(font_map[ch], -1)}
                  for ch in font_map},
        "note": "Glyphs read from the live title frame (ASCII) and mapped via the known "
                "SMB strings '1 PLAYER GAME' / '2 PLAYER GAME'. Complete the font in GMS "
                "with the remaining letters/digits (and a CJK pixel font for 忐忑的心).",
    }
    json.dump(font, open(A / "font.json", "w"), indent=2)
    print(f"Wrote font_atlas.png + font.json  (chars: {''.join(sorted(c for c in font_map if c!=' '))})")


if __name__ == "__main__":
    main()
