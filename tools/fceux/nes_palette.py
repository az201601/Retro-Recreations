#!/usr/bin/env python3
"""NES color palettes for rendering extracted tiles.

FCEUX_DEFAULT: the exact 64-entry palette the headless core uses by default
(copied from libretro-fceumm src/palettes/palettes.h, `palette[512]`,
entries 0-63; entries 14/15/29-31/46/47/62/63 are $0D black on hardware,
FCEUX renders them as pure black). Static renders made with this palette
match emulator screenshots taken with default settings.

GRAY: neutral 4-level gray used when the game's real sub-palette is unknown
(index 0 is treated as transparent by the sprite tools).
"""
import argparse
import json

# (r, g, b) for NES color $00-$3F. Source: libretro-fceumm palettes.h.
FCEUX_DEFAULT = (
    (117, 117, 117), (36, 24, 142), (0, 0, 170), (69, 0, 158),
    (142, 0, 117), (170, 0, 16), (166, 0, 0), (125, 8, 0),
    (65, 44, 0), (0, 69, 0), (0, 81, 0), (0, 60, 20),
    (24, 60, 93), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (190, 190, 190), (0, 113, 239), (32, 56, 239), (130, 0, 243),
    (190, 0, 190), (231, 0, 89), (219, 40, 0), (203, 77, 12),
    (138, 113, 0), (0, 150, 0), (0, 170, 0), (0, 146, 56),
    (0, 130, 138), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (255, 255, 255), (60, 190, 255), (93, 150, 255), (207, 138, 255),
    (247, 121, 255), (255, 117, 182), (255, 117, 97), (255, 154, 56),
    (243, 190, 60), (130, 211, 16), (77, 223, 73), (89, 251, 154),
    (0, 235, 219), (121, 121, 121), (0, 0, 0), (0, 0, 0),
    (255, 255, 255), (170, 231, 255), (199, 215, 255), (215, 203, 255),
    (255, 199, 255), (255, 199, 219), (255, 190, 178), (255, 219, 170),
    (255, 231, 162), (227, 255, 162), (170, 243, 190), (178, 255, 207),
    (158, 255, 243), (199, 199, 199), (0, 0, 0), (0, 0, 0),
)

GRAY4 = ((0, 0, 0), (85, 85, 85), (170, 170, 170), (255, 255, 255))


def subpalette(pal_ram_entry, nes_palette=FCEUX_DEFAULT):
    """Map 4 NES color indices (one 2bpp sub-palette) to RGB triples."""
    return tuple(nes_palette[c & 0x3F] for c in pal_ram_entry)


def main():
    ap = argparse.ArgumentParser(description="Dump an NES palette as JSON.")
    ap.add_argument("--which", default="fceux", choices=["fceux", "gray"])
    ap.add_argument("--json", default=None)
    a = ap.parse_args()
    pal = FCEUX_DEFAULT if a.which == "fceux" else GRAY4 * 16
    if a.json:
        json.dump([[r, g, b] for r, g, b in pal], open(a.json, "w"))
        print("wrote %s" % a.json)
    else:
        for i, (r, g, b) in enumerate(pal):
            print("$%02X  #%02X%02X%02X" % (i, r, g, b))


if __name__ == "__main__":
    main()
