#!/usr/bin/env python3
"""Extract CHR tilesets from a ROM to PNGs + a JSON manifest.

Renders every CHR bank as a tile grid (grayscale: the game's real colors
live in palette RAM at run time, see dump_runtime.py). Also writes a
contact sheet of all banks and per-tile hashes for dedup work.

    python3 extract_tilesets.py --rom game.nes --out out/game/tilesets
    python3 extract_tilesets.py --rom game.nes --out out/x --bank-size 8 --scale 4

CHR-RAM games have no static tiles; the tool says so and exits 2.
"""
import argparse
import json
import os

from chr import decode_chr, describe_bank, render_tiles, tile_hashes
from nes_rom import load_chr


def main():
    ap = argparse.ArgumentParser(description="Extract CHR tilesets to PNG.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--out", required=True, help="output directory")
    ap.add_argument("--bank-size", type=int, default=4, choices=[4, 8],
                    help="KiB per PNG (4 = one MMC1/MMC3 bank, 8 = full pattern table)")
    ap.add_argument("--scale", type=int, default=2)
    ap.add_argument("--cols", type=int, default=16, help="tiles per row")
    ap.add_argument("--grid", action="store_true", help="draw tile grid lines")
    a = ap.parse_args()

    try:
        info, banks = load_chr(a.rom, bank_size=a.bank_size * 1024)
    except ValueError as e:
        print("note: %s" % e)
        return 2
    os.makedirs(a.out, exist_ok=True)

    manifest = {"rom": info["file"], "mapper": info["mapper"],
                "bank_size": a.bank_size * 1024, "scale": a.scale,
                "banks": []}
    seen = {}  # tile hash -> (bank, index) of first occurrence
    dupes = 0
    for bi, bank in enumerate(banks):
        tiles = decode_chr(bank)
        hashes = tile_hashes(tiles)
        for ti, h in enumerate(hashes):
            if h in seen:
                dupes += 1
            else:
                seen[h] = (bi, ti)
        img = render_tiles(tiles, scale=a.scale, cols=a.cols, grid=a.grid)
        name = "chr_%02d_%dk.png" % (bi, a.bank_size)
        img.save(os.path.join(a.out, name))
        stat = describe_bank(tiles)
        stat.update({"bank": bi, "file": name, "hashes": hashes})
        manifest["banks"].append(stat)
        print("bank %2d: %3d tiles, %3d unique, %3d blank -> %s"
              % (bi, stat["tiles"], stat["unique"], stat["blank"], name))

    # contact sheet: all banks stacked, same scale
    from PIL import Image
    sheets = [Image.open(os.path.join(a.out, b["file"])) for b in manifest["banks"]]
    w = max(s.width for s in sheets)
    sheet = Image.new("RGB", (w, sum(s.height for s in sheets) + 8 * (len(sheets) - 1)),
                      (32, 32, 32))
    y = 0
    for s in sheets:
        sheet.paste(s, (0, y))
        y += s.height + 8
    sheet.save(os.path.join(a.out, "contact_sheet.png"))

    manifest["tiles_total"] = sum(b["tiles"] for b in manifest["banks"])
    manifest["tiles_unique_all_banks"] = len(seen)
    manifest["tiles_duplicated_across_banks"] = dupes
    json.dump(manifest, open(os.path.join(a.out, "tilesets.json"), "w"), indent=1)
    print("tiles: %d total, %d unique across banks, %d cross-bank dupes"
          % (manifest["tiles_total"], len(seen), dupes))
    print("wrote %s" % a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
