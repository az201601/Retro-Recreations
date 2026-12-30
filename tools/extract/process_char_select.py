#!/usr/bin/env python3
"""
Post-process FCEUX character-select captures into GameMaker 1.4.1760 assets.

Usage:
    python3 process_char_select.py <workdir> <outdir>

<workdir> must contain the badge-pair captures produced by
capture_char_select.lua:
    badge1_leo_on.ppm / badge1_leo_off.ppm
    badge1_mikey_on.ppm / badge1_mikey_off.ppm
    badge1_donnie_on.ppm / badge1_donnie_off.ppm
    badge1_raph_on.ppm / badge1_raph_off.ppm
    badge2_on.ppm / badge2_off.ppm

The off captures are clean sources for the header, frame, and portraits.
The on/off pairs provide badge colors and validate each cropped composite.
The badge silhouette comes from its six NES sprites: an on/off difference
alone cannot distinguish opaque black sprite pixels from black background.
Opaque black badge pixels are retained; everything outside the sprite mask
is transparent.

Exact layout (256x240 NES coordinates):
    Header "SELECT YOUR TURTLE"  x=56..198,  y=25..31    143x7
    Frames (gold border)         x=40..119 / 136..215,
                                 y=40..119 / 136..215    80x80 each
    Portrait interiors           x=48..111 / 144..207,
                                 y=48..111 / 144..207    64x64 each
    Badges                       24x25, drawn at (box_x, box_y - 6)

Turtle order (row-major): 0=Leonardo (katana, top-left),
1=Michelangelo (nunchaku, top-right), 2=Donatello (bo staff, bottom-left),
3=Raphael (sai, bottom-right).
"""

import os
import sys
from PIL import Image
import numpy as np

HEADER_RECT = (56, 25, 199, 32)          # 143 x 7
FRAME_RECT = (40, 40, 120, 120)          # 80 x 80
PORTRAIT_RECTS = [
    (48, 48, 112, 112),                  # 0 Leonardo
    (144, 48, 208, 112),                 # 1 Michelangelo
    (48, 144, 112, 208),                 # 2 Donatello
    (144, 144, 208, 208),                # 3 Raphael
]
BADGE_W, BADGE_H = 24, 25
BADGE_1P_SOURCES = [
    ("badge1_leo", (40, 34)),
    ("badge1_mikey", (136, 34)),
    ("badge1_donnie", (40, 130)),
    ("badge1_raph", (136, 130)),
]
BADGE_2P_SOURCES = [("badge2", (136, 34))]

# Nonzero pixels in the six 8x16 NES sprites that draw a badge. The digits
# are the original sprite pixel values; '.' is transparent. These rows are
# translated to the 24x25 bounds at (box_x, box_y - 6). Keeping the sprite
# mask explicit preserves intentional opaque black pixels, which a simple
# on/off difference or black-to-transparent conversion would lose.
BADGE_SPRITE_ROWS = (
    ".3333333333333333333331.",
    "333333111133333333333331",
    "332221122312222222222332",
    "332111222311111111111332",
    "332112222311111111111332",
    "332112222311111111111332",
    "332111222311111111111332",
    "332111222311122222311332",
    "332111222311122312231332",
    "332111222311122312231332",
    "332111222311122222331332",
    "332111222311122333311332",
    "332112222231122311111332",
    "332112222231122311111332",
    "332113333331133311111332",
    "332111111111111111111332",
    "333333333331111133333332",
    ".3333333333311113333332.",
    "..22222222233111332222..",
    "............3311332.....",
    ".............331332.....",
    "..............33332.....",
    "...............3332.....",
    "................332.....",
    ".................22.....",
)
BADGE_MASK = np.array(
    [[pixel != "." for pixel in row] for row in BADGE_SPRITE_ROWS],
    dtype=bool,
)
assert BADGE_MASK.shape == (BADGE_H, BADGE_W)

# Badge-free captures for each turtle's colored (highlighted) portrait.
COLORED_SRC = {
    0: "badge1_leo_off.ppm",
    1: "badge1_mikey_off.ppm",
    2: "badge1_donnie_off.ppm",
    3: "badge1_raph_off.ppm",
}
# Badge-free captures for each turtle's gray (unselected) portrait.
GRAY_SRC = {
    0: "badge1_mikey_off.ppm",
    1: "badge1_leo_off.ppm",
    2: "badge1_leo_off.ppm",
    3: "badge1_leo_off.ppm",
}
TURTLE_NAMES = ["leo", "mikey", "donnie", "raph"]


def transparent(rect_img: Image.Image) -> Image.Image:
    """Convert pure black pixels in non-badge artwork to transparent."""
    src = rect_img.convert("RGB")
    out = Image.new("RGBA", src.size)
    sp = src.load()
    dp = out.load()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            r, g, b = sp[x, y]
            if (r, g, b) == (0, 0, 0):
                dp[x, y] = (r, g, b, 0)
            else:
                dp[x, y] = (r, g, b, 255)
    return out


def load_badge_pairs(load, sources):
    """Load aligned on/off crops for color and composite validation."""
    pairs = []
    for tag, (x, y) in sources:
        rect = (x, y, x + BADGE_W, y + BADGE_H)
        on = np.array(load(tag + "_on.ppm").crop(rect), dtype=np.uint8)
        off = np.array(load(tag + "_off.ppm").crop(rect), dtype=np.uint8)
        assert np.any(on != off), f"{tag}: no badge difference found"
        pairs.append((on, off))
    return pairs


def save_clean_badge(pairs, mask, allowed_colors, out_path):
    """Write a tight RGBA badge and verify it against every source pair."""
    first_on = pairs[0][0]
    for on, off in pairs:
        # The badge artwork is fixed; only the underlying screen may vary.
        assert np.array_equal(on[mask], first_on[mask]), \
            "badge pixels changed between selections"
        assert np.array_equal(on[~mask], off[~mask]), \
            "unexpected screen difference outside badge mask"
        composite = off.copy()
        composite[mask] = first_on[mask]
        assert np.array_equal(composite, on), \
            "clean badge does not reproduce the FCEUX frame"

    colors = {tuple(int(v) for v in color) for color in first_on[mask]}
    assert colors <= allowed_colors, f"contaminating colors in badge: {colors}"

    rgba = np.zeros((BADGE_H, BADGE_W, 4), dtype=np.uint8)
    rgba[..., :3] = first_on
    rgba[..., 3] = mask.astype(np.uint8) * 255
    rgba[~mask, :3] = 0
    Image.fromarray(rgba).save(out_path)


def main():
    workdir = sys.argv[1] if len(sys.argv) > 1 else "/home/user/tools/work"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "assets/graphics/char_select"
    os.makedirs(outdir, exist_ok=True)

    def load(name):
        img = Image.open(os.path.join(workdir, name)).convert("RGB")
        assert img.size == (256, 240), f"{name}: expected 256x240, got {img.size}"
        return img

    # This badge-off capture is clean for the header and frame.
    clean = load("badge1_leo_off.ppm")
    assert clean.getpixel((60, 28)) == (252, 252, 252), "header pixel mismatch"
    assert clean.getpixel((44, 40)) == (136, 112, 0), "frame gold pixel mismatch"

    # Header
    transparent(clean.crop(HEADER_RECT)).save(
        os.path.join(outdir, "spr_char_select_header.png"))
    print("spr_char_select_header.png 143 x 7 at (56,25)")

    # Frame (gold border only; interior fully transparent so any portrait
    # can be drawn inside without the source portrait leaking through)
    frame = transparent(clean.crop(FRAME_RECT))
    fp = frame.load()
    for yy in range(8, 72):
        for xx in range(8, 72):
            fp[xx, yy] = (0, 0, 0, 0)
    frame.save(os.path.join(outdir, "spr_char_select_frame.png"))
    print("spr_char_select_frame.png 80 x 80 at (40,40)")

    # Portraits: use badge-off captures so no badge tail leaks into a crop.
    for i, rect in enumerate(PORTRAIT_RECTS):
        name = TURTLE_NAMES[i]
        transparent(load(GRAY_SRC[i]).crop(rect)).save(
            os.path.join(outdir, f"spr_char_select_{name}_gray.png"))
        transparent(load(COLORED_SRC[i]).crop(rect)).save(
            os.path.join(outdir, f"spr_char_select_{name}.png"))
        print(f"spr_char_select_{name}.png + _gray 64 x 64 at ({rect[0]},{rect[1]})")

    # Both badges use the same NES sprite silhouette; only their colors differ.
    pairs1 = load_badge_pairs(load, BADGE_1P_SOURCES)
    pairs2 = load_badge_pairs(load, BADGE_2P_SOURCES)

    black_white_blue = {(0, 0, 0), (252, 252, 252), (0, 112, 236)}
    black_white_red = {(0, 0, 0), (252, 252, 252), (216, 40, 0)}
    save_clean_badge(
        pairs1, BADGE_MASK, black_white_blue,
        os.path.join(outdir, "spr_char_select_badge_1p.png"))
    save_clean_badge(
        pairs2, BADGE_MASK, black_white_red,
        os.path.join(outdir, "spr_char_select_badge_2p.png"))
    print("spr_char_select_badge_1p.png 24 x 25; draw at (box_x, box_y-6)")
    print("spr_char_select_badge_2p.png 24 x 25; draw at (box_x, box_y-6)")

    # Palette reference
    pal = ["#000000", "#FCFCFC", "#887000", "#BCBCBC", "#747474",
           "#0070EC", "#00A800", "#FC9838", "#BC00BC", "#D82800"]
    sw = Image.new("RGB", (len(pal) * 16, 16))
    for i, h in enumerate(pal):
        c = tuple(int(h[j:j + 2], 16) for j in (1, 3, 5))
        for y in range(16):
            for x in range(16):
                sw.putpixel((i * 16 + x, y), c)
    sw.save(os.path.join(outdir, "palette_char_select.png"))
    with open(os.path.join(outdir, "palette_char_select.txt"), "w") as f:
        f.write("FCEUX default NES palette - colors used on character select\n")
        for h in pal:
            f.write(h + "\n")

    print("Done ->", outdir)


if __name__ == "__main__":
    main()
