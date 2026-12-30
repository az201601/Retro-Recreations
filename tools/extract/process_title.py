#!/usr/bin/env python3
"""
Post-process the FCEUX title-screen capture into GameMaker 1.4.1760 assets.

Usage:
    python3 process_title.py title_raw.ppm ../assets/graphics/title

Input:  24-bit PPM dumped by capture_title.lua (256x240, FCEUX palette)
Output: PNGs; transparent variants turn FCEUX black (0,0,0) into alpha 0.

Exact title-screen layout (256x240 NES coordinates):
    ULTRA Games logo   x=80..183,  y=32..53    <- REMOVED
    TMNT II logo       x=40..215,  y=63..127   <- kept
    (C) KONAMI 1990    x=80..182,  y=144..151  <- REMOVED
    Turtle cursor      x=72..87,   y=174..186  <- kept
    "1 TURTLE"         x=97..158,  y=177..183  <- kept
    "2 TURTLES"        x=96..166,  y=193..199  <- kept

Palette actually used on the title screen (FCEUX default NES palette):
    #000000 black       #FCFCFC white
    #D82800 red-orange  #4CDC48 light green
    #24188C dark blue   #009400 dark green
"""

import os
import sys
from PIL import Image

# Legal/branding regions to blank out (with a small safety margin)
REMOVE_RECTS = [
    (76, 28, 188, 58),   # ULTRA GAMES logo + registered mark
    (76, 140, 188, 156), # (C) KONAMI 1990
]

SPRITES = {
    "spr_title_logo.png":        (40, 63, 216, 128),   # 176 x 65
    "spr_title_menu_1turtle.png":(97, 177, 159, 184),  #  62 x 7
    "spr_title_menu_2turtles.png":(96, 193, 167, 200), #  71 x 7
    "spr_title_cursor.png":      (72, 174, 88, 187),   #  16 x 13
}


def transparent(rect_img: Image.Image) -> Image.Image:
    """Convert pure black pixels to transparent, preserving exact NES RGB."""
    src = rect_img.convert("RGB")
    out = Image.new("RGBA", src.size)
    sp = src.load()
    dp = out.load()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            r, g, b = sp[x, y]
            dp[x, y] = (r, g, b, 0) if (r, g, b) == (0, 0, 0) else (r, g, b, 255)
    return out


def main():
    ppm = sys.argv[1] if len(sys.argv) > 1 else "title_raw.ppm"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "../assets/graphics/title"
    os.makedirs(outdir, exist_ok=True)

    img = Image.open(ppm).convert("RGB")
    assert img.size == (256, 240), f"Expected 256x240, got {img.size}"

    # Sanity check: verify red/blue are not swapped (JSNES bug guard)
    assert img.getpixel((100, 32)) == (216, 40, 0), "Unexpected ULTRA red pixel - check emulator palette"
    assert img.getpixel((98, 33)) == (36, 24, 140), "Unexpected ULTRA blue pixel - check emulator palette"

    cleaned = img.copy()
    cp = cleaned.load()
    for x0, y0, x1, y1 in REMOVE_RECTS:
        for y in range(y0, y1):
            for x in range(x0, x1):
                cp[x, y] = (0, 0, 0)

    # 1) Full cleaned 256x240 screen (black background) - optional drop-in background
    cleaned.save(os.path.join(outdir, "bg_title_clean.png"))
    transparent(cleaned).save(os.path.join(outdir, "bg_title_clean_transparent.png"))

    # 2) Logo-only 256x240 background (for code-driven menu)
    logo_only = Image.new("RGB", (256, 240), (0, 0, 0))
    logo_only.paste(img.crop((40, 63, 216, 128)), (40, 63))
    logo_only.save(os.path.join(outdir, "bg_title_logo_only.png"))
    transparent(logo_only).save(os.path.join(outdir, "spr_title_logo_fullscreen.png"))

    # 3) Individual transparent sprites with native NES pixel dimensions
    for name, rect in SPRITES.items():
        transparent(img.crop(rect)).save(os.path.join(outdir, name))
        print(f"{name:28s} {rect[2]-rect[0]:3d} x {rect[3]-rect[1]:3d}  at ({rect[0]},{rect[1]})")

    # 4) Color reference swatch (GMS-friendly)
    pal = ["#000000", "#FCFCFC", "#D82800", "#4CDC48", "#24188C", "#009400"]
    sw = Image.new("RGB", (len(pal) * 16, 16))
    for i, h in enumerate(pal):
        c = tuple(int(h[j:j + 2], 16) for j in (1, 3, 5))
        for y in range(16):
            for x in range(16):
                sw.putpixel((i * 16 + x, y), c)
    sw.save(os.path.join(outdir, "palette_title.png"))
    with open(os.path.join(outdir, "palette_title.txt"), "w") as f:
        f.write("FCEUX default NES palette - colors used on title screen\n")
        for h in pal:
            f.write(h + "\n")

    print("Done ->", outdir)


if __name__ == "__main__":
    main()
