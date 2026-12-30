#!/usr/bin/env python3
"""
Post-process FCEUX character-select captures into GameMaker 1.4.1760 assets.

Usage:
    python3 process_char_select.py <workdir> <outdir>

<workdir> must contain the PPM captures produced by the Lua probes:
    cs_f480.ppm            clean screen, Leonardo highlighted (blue), no badge
    csc_sel1.ppm           Michelangelo highlighted (orange)
    csc_sel3.ppm           Donatello highlighted (purple)
    t3_t3.ppm              Raphael highlighted (red)
    c22_after_start2.ppm   2P mode with 1P + 2P badges visible

Output: transparent PNG sprites (black -> alpha 0, except badges which keep
opaque black fill so they cover the frame corner) + palette reference.

Exact layout (256x240 NES coordinates):
    Header "SELECT YOUR TURTLE"  x=56..198,  y=25..31    143x7
    Frames (gold border)         x=40..119 / 136..215,
                                 y=40..119 / 136..215    80x80 each
    Portrait interiors           x=48..111 / 144..207,
                                 y=48..111 / 144..207    64x64 each
    1P badge                     x=40..61,   y=30..47    22x18
    2P badge                     x=130..159, y=30..47    30x18

Turtle order (row-major): 0=Leonardo (katana, top-left),
1=Michelangelo (nunchaku, top-right), 2=Donatello (bo staff, bottom-left),
3=Raphael (sai, bottom-right).
"""

import os
import sys
from PIL import Image

HEADER_RECT = (56, 25, 199, 32)          # 143 x 7
FRAME_RECT = (40, 40, 120, 120)          # 80 x 80
PORTRAIT_RECTS = [
    (48, 48, 112, 112),                  # 0 Leonardo
    (144, 48, 208, 112),                 # 1 Michelangelo
    (48, 144, 112, 208),                 # 2 Donatello
    (144, 144, 208, 208),                # 3 Raphael
]
BADGE_1P_RECT = (40, 30, 65, 58)         # 25 x 28 (includes speech-bubble tail)
BADGE_2P_RECT = (130, 30, 165, 58)       # 35 x 28 (includes speech-bubble tail)

# Which capture holds each turtle's colored (highlighted) portrait
COLORED_SRC = {
    0: "cs_f480.ppm",
    1: "csc_sel1.ppm",
    2: "csc_sel3.ppm",
    3: "t3_t3.ppm",
}
# Which capture holds each turtle's gray (unselected) portrait
# (in cs_f480 only Leonardo is colored; in csc_sel1 Leonardo is gray)
GRAY_SRC = {
    0: "csc_sel1.ppm",
    1: "cs_f480.ppm",
    2: "cs_f480.ppm",
    3: "cs_f480.ppm",
}
TURTLE_NAMES = ["leo", "mikey", "donnie", "raph"]


def transparent(rect_img: Image.Image, keep_black_opaque: bool = False) -> Image.Image:
    """Convert pure black pixels to transparent (unless keep_black_opaque)."""
    src = rect_img.convert("RGB")
    out = Image.new("RGBA", src.size)
    sp = src.load()
    dp = out.load()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            r, g, b = sp[x, y]
            if (r, g, b) == (0, 0, 0) and not keep_black_opaque:
                dp[x, y] = (r, g, b, 0)
            else:
                dp[x, y] = (r, g, b, 255)
    return out


def main():
    workdir = sys.argv[1] if len(sys.argv) > 1 else "/home/user/tools/work"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "assets/graphics/char_select"
    os.makedirs(outdir, exist_ok=True)

    def load(name):
        img = Image.open(os.path.join(workdir, name)).convert("RGB")
        assert img.size == (256, 240), f"{name}: expected 256x240, got {img.size}"
        return img

    clean = load("cs_f480.ppm")
    # Sanity: header white pixel + gold frame pixel (JSNES red/blue guard)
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

    # Portraits: gray (unselected) from clean capture, colored from each capture
    for i, rect in enumerate(PORTRAIT_RECTS):
        name = TURTLE_NAMES[i]
        transparent(load(GRAY_SRC[i]).crop(rect)).save(
            os.path.join(outdir, f"spr_char_select_{name}_gray.png"))
        colored = load(COLORED_SRC[i])
        transparent(colored.crop(rect)).save(
            os.path.join(outdir, f"spr_char_select_{name}.png"))
        print(f"spr_char_select_{name}.png + _gray 64 x 64 at ({rect[0]},{rect[1]})")

    # Badges (opaque black fill so they cover the frame corner)
    badges = load("c22_after_start2.ppm")
    transparent(badges.crop(BADGE_1P_RECT), keep_black_opaque=True).save(
        os.path.join(outdir, "spr_char_select_badge_1p.png"))
    transparent(badges.crop(BADGE_2P_RECT), keep_black_opaque=True).save(
        os.path.join(outdir, "spr_char_select_badge_2p.png"))
    print("spr_char_select_badge_1p.png 25 x 28 at (40,30)")
    print("spr_char_select_badge_2p.png 35 x 28 at (130,30)")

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
