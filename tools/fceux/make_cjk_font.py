"""
make_cjk_font.py — hand-authored 16x16 SMB-style pixel font for the four CJK
glyphs in the title subtitle: 忐 忑 的 心.

No vision is available and no CJK font exists in the sandbox, so these are
authored as explicit 16x16 bitmaps ('#' = ink, '.' = empty), white ink on a
transparent background, at the same native pixel scale as the 8x8 SMB Latin
font (so they render crisply on the 256x240 NES canvas).

The bitmap SOURCE is the list below — edit any row to nudge a stroke, then
re-run this script. Output:
  assets/title/cjk_font_strip.png  (64x16, 4 x 16x16 subimages, order 忐忑的心)
  assets/title/cjk_font.json       (char -> subimage map + metadata)
"""
import json
import numpy as np
from PIL import Image

GLYPHS = {
    # 忐 = 上 (top) + 心 (bottom)
    "\u5fd0": [
        "................",
        "................",
        "......####......",
        "................",
        "....######......",
        ".......##.......",
        ".......##.......",
        ".......##.......",
        "............##..",
        "..##...##...##..",
        "..##...##...##..",
        "...##########...",
        ".....#########..",
        "........########",
        "...........#####",
        "..............#.",
    ],
    # 忑 = 下 (top) + 心 (bottom)
    "\u5fd1": [
        "................",
        "................",
        "......######....",
        "................",
        ".......##.......",
        "..##...##.......",
        ".......##.......",
        ".......##.......",
        "............##..",
        "..##...##...##..",
        "..##...##...##..",
        "...##########...",
        ".....#########..",
        "........########",
        "...........#####",
        "..............#.",
    ],
    # 的 = 白 (left) + 勺 (right)
    "\u7684": [
        "................",
        "......#.........",
        ".....#..........",
        "....#...........",
        "...######.......",
        "...#....#.......",
        "...######.......",
        "...#....#.......",
        "...######.......",
        "................",
        "........#####...",
        "........#...#...",
        "........#.#.#...",
        "........#...#...",
        "........#..##...",
        "........#.......",
    ],
    # 心 (heart) — also used standalone inside 忐/忑
    "\u5fc3": [
        "................",
        "................",
        "................",
        "............##..",
        "..##...##...##..",
        "..##...##...##..",
        "...##########...",
        ".....#########..",
        "........########",
        "...........#####",
        "............###.",
        "..............#.",
        "................",
        "................",
        "................",
        "................",
    ],
}

ORDER = ["\u5fd0", "\u5fd1", "\u7684", "\u5fc3"]  # 忐 忑 的 心
W = H = 16


def bitmap_to_rgba(rows):
    arr = np.zeros((H, W, 4), dtype=np.uint8)
    for y, row in enumerate(rows):
        assert len(row) == W, f"row {y} width {len(row)} != {W}"
        for x, c in enumerate(row):
            if c == "#":
                arr[y, x] = [255, 255, 255, 255]
    return arr


def main():
    strips = []
    for ch in ORDER:
        strips.append(bitmap_to_rgba(GLYPHS[ch]))
    sheet = np.concatenate(strips, axis=1)  # horizontal strip, 4 subimages
    img = Image.fromarray(sheet, "RGBA")
    out_png = "assets/title/cjk_font_strip.png"
    img.save(out_png)

    meta = {
        "glyphs": ORDER,
        "width": W,
        "height": H,
        "subimages": len(ORDER),
        "ink": "white on transparent (matches SMB font pixel scale)",
        "order_note": "subimage index == position in 'glyphs' list (忐=0, 忑=1, 的=2, 心=3)",
        "codepoints": {ch: ord(ch) for ch in ORDER},
    }
    with open("assets/title/cjk_font.json", "w") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)

    # ASCII sanity print
    print(f"Wrote {out_png} ({sheet.shape[1]}x{H}) and cjk_font.json")
    for idx, ch in enumerate(ORDER):
        print(f"\n--- subimage {idx} : U+{ord(ch):04X} {ch} ---")
        for row in GLYPHS[ch]:
            print(row)


if __name__ == "__main__":
    main()
