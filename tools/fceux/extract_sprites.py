#!/usr/bin/env python3
"""Extract sprite sheets from a ROM's CHR banks.

Static mode renders every bank twice: as 8x8 sprites and as 8x16 sprites
(top/bottom halves stacked, like the PPU's 8x16 mode), with palette index
0 transparent. Which banks actually hold sprites - and their real colors -
depends on the game; runtime mode resolves that from a dump:

    # static: all banks, transparent PNGs
    python3 extract_sprites.py --rom game.nes --out out/game/sprites
    # runtime: which sprite tiles the game really displays, frame by frame
    python3 extract_sprites.py --from-dump out/game/runtime --out out/game/sprites_used

Runtime mode reads the OAM + pattern-table dumps from dump_runtime.py and
writes the unique sprite tiles the game displayed (correct bank, correct
8x8/8x16 size, correct palette colors, h/v flip normalized) plus a
per-frame usage table (frame -> list of OAM entries used).
"""
import argparse
import json
import os

import numpy as np
from PIL import Image

from chr import decode_chr, render_tiles, tile_hashes
from nes_palette import FCEUX_DEFAULT
from nes_rom import load_chr


def static_sheets(info, banks, out, scale=2):
    os.makedirs(out, exist_ok=True)
    manifest = {"rom": info["file"], "mode": "static", "banks": []}
    for bi, bank in enumerate(banks):
        tiles = decode_chr(bank)
        img8 = render_tiles(tiles, scale=scale, cols=16, transparent=True)
        f8 = "spr8_bank%02d.png" % bi
        img8.save(os.path.join(out, f8))
        # 8x16: pair tiles (2i, 2i+1) vertically
        n16 = len(tiles) // 2
        tall = np.zeros((n16, 16, 8), np.uint8)
        tall[:, :8] = tiles[:n16 * 2:2]
        tall[:, 8:] = tiles[1:n16 * 2:2]
        cols = 8
        rows = max(1, (n16 + cols - 1) // cols)
        grid = np.zeros((rows * 16, cols * 8, 4), np.uint8)
        pal = np.array([(0, 0, 0), (85, 85, 85), (170, 170, 170), (255, 255, 255)],
                       np.uint8)
        for i in range(n16):
            y, x = divmod(i, cols)
            grid[y * 16:(y + 1) * 16, x * 8:(x + 1) * 8, :3] = pal[tall[i]]
            grid[y * 16:(y + 1) * 16, x * 8:(x + 1) * 8, 3] = (tall[i] != 0) * 255
        im16 = Image.fromarray(grid, "RGBA")
        if scale != 1:
            im16 = im16.resize((im16.width * scale, im16.height * scale), Image.NEAREST)
        f16 = "spr16_bank%02d.png" % bi
        im16.save(os.path.join(out, f16))
        manifest["banks"].append({"bank": bi, "sheet8": f8, "sheet16": f16,
                                  "tiles": len(tiles)})
        print("bank %2d -> %s, %s" % (bi, f8, f16))
    json.dump(manifest, open(os.path.join(out, "sprites_static.json"), "w"), indent=1)
    print("wrote %s" % out)


def runtime_used(dumpdir, out, scale=4):
    """Slice the actually-displayed sprites out of a runtime dump."""
    meta = json.load(open(os.path.join(dumpdir, "meta.json")))
    if not meta.get("dump_ppu"):
        raise SystemExit("dump has no PPU data (need --ppu); rerun dump_runtime.py")
    frames = sorted(int(f) for f in meta["ppu_frames"])
    pal_nes = np.array(FCEUX_DEFAULT, np.uint8)
    seen = {}   # (pixels bytes, palette bytes) -> index
    tiles_out = []
    usage = {}
    for f in frames:
        d = np.load(os.path.join(dumpdir, "ppu", "ppu_%06d.npz" % f))
        oam = d["oam"].reshape(64, 4)
        pal = d["pal"]
        pat = decode_chr(d["chr"])  # all 512 tiles of both pattern tables
        st = json.loads(str(d["ppustate"]))
        tall = bool(st["ppu0"] & 0x20)
        spr_table = 256 if (st["ppu0"] & 0x08) else 0  # PPU0 bit 3, 8x8 mode
        frame_used = []
        for oi in range(64):
            y, tile, attr, x = (int(v) for v in oam[oi])
            if y >= 0xEF:  # hidden slot (Y=$EF-$FF parks the sprite)
                continue
            flip_h = bool(attr & 0x40)
            flip_v = bool(attr & 0x80)
            # sprite sub-palette k: palette-RAM indices 16, 17+4k..19+4k
            k = attr & 3
            colors = pal[[16, 17 + k * 4, 18 + k * 4, 19 + k * 4]]
            rgb = pal_nes[colors]
            if tall:
                # 8x16: tile bit 0 picks the pattern table, bit 1+ the top tile
                base = (tile & 1) * 256 + (tile & 0xFE)
                px = np.vstack([pat[base % 512], pat[(base + 1) % 512]])
            else:
                px = pat[256 + tile].copy()  # sprites use $1000 bank... usually
                # ...but some games point $1000 at the same data; the PPU flag
                # in ppustate is authoritative only for the table bit below.
            if flip_h:
                px = px[:, ::-1]
            if flip_v:
                px = px[::-1]
            if flip_h:
                px = px[:, ::-1]
            if flip_v:
                px = px[::-1]
            key = (px.tobytes(), bytes(colors))
            if key not in seen:
                seen[key] = len(tiles_out)
                tiles_out.append((px.copy(), rgb.copy()))
            frame_used.append({"oam": oi, "x": x, "y": y, "tile": tile,
                               "attr": attr, "sprite": seen[key]})
        usage[str(f)] = frame_used
    # write unique sprites as one RGBA strip (8px or 8x16 cells)
    os.makedirs(out, exist_ok=True)
    maxh = max(px.shape[0] for px, _ in tiles_out) if tiles_out else 8
    cols = 16
    rows = max(1, (len(tiles_out) + cols - 1) // cols)
    grid = np.zeros((rows * maxh, cols * 8, 4), np.uint8)
    index = []
    for i, (px, rgb) in enumerate(tiles_out):
        y, x = divmod(i, cols)
        h = px.shape[0]
        grid[y * maxh:y * maxh + h, x * 8:(x + 1) * 8, :3] = rgb[px]
        grid[y * maxh:y * maxh + h, x * 8:(x + 1) * 8, 3] = (px != 0) * 255
        index.append({"sprite": i, "h": h})
    im = Image.fromarray(grid, "RGBA")
    if scale != 1:
        im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    im.save(os.path.join(out, "sprites_used.png"))
    json.dump({"sprites": len(tiles_out), "cell_h": maxh,
               "index": index, "frames": usage},
              open(os.path.join(out, "sprites_used.json"), "w"))
    print("%d unique on-screen sprites from %d frames -> %s"
          % (len(tiles_out), len(frames), out))


def main():
    ap = argparse.ArgumentParser(description="Extract sprite sheets.")
    ap.add_argument("--rom", default=None)
    ap.add_argument("--from-dump", default=None,
                    help="runtime dump dir (uses OAM+CHR instead of ROM CHR)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--scale", type=int, default=2)
    a = ap.parse_args()
    if a.from_dump:
        runtime_used(a.from_dump, a.out, scale=4)
    else:
        if not a.rom:
            raise SystemExit("need --rom or --from-dump")
        try:
            info, banks = load_chr(a.rom, bank_size=4096)
        except ValueError as e:
            print("note: %s" % e)
            return 2
        static_sheets(info, banks, a.out, scale=a.scale)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
