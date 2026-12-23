#!/usr/bin/env python3
"""Export the authentic World 1-1 CHR palettes as GameMaker 1.4 sprite strips.

The 8x8 patterns are decoded from the local Super Mario Bros. ROM and colored with the
live gameplay palette/master RGB values captured from FCEUX. Every strip has 256
subimages in ROM tile order (0x00..0xFF), suitable for GMS 1.4's Create from Strip.
The Goomba sheet is composed from the original four 8x8 OAM tiles (0x70..0x73).

Run with the repository virtualenv (Pillow is required):
    .venv/bin/python tools/export_world1_assets.py
"""

import json
import sys
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

from tools.fceux_client import DEFAULT_ROM, FCEUX  # noqa: E402

OUT_DIR = REPO / "world1_1" / "assets"


def level_video_state():
    """Return live CHR, palette RAM and FCEUX master RGB for a settled World 1-1 frame."""
    with FCEUX(DEFAULT_ROM) as emu:
        emu.step(200)  # settled title screen
        emu.step_pad(1, ["START"])
        emu.pad(0)
        emu.step(180)  # intro card has ended; World 1-1 graphics/palettes are active
        state = {
            "bg_chr": bytes(emu.ppu_read(0x1000, 0x1000)),
            "obj_chr": bytes(emu.ppu_read(0x0000, 0x1000)),
            "palette": emu.palette(),
            "master": emu.pal_master(),
        }
    if len(state["bg_chr"]) != 0x1000 or len(state["obj_chr"]) != 0x1000:
        raise RuntimeError("FCEUX did not return both 4 KB CHR pattern tables")
    if len(state["palette"]) != 32 or len(state["master"]) != 64:
        raise RuntimeError("Unexpected FCEUX palette/master-palette size")
    return state


def tile_rows(chr4k, tile_id, flip_x=False, flip_y=False):
    """Decode one NES 2bpp pattern-table tile into 8 rows of palette indices."""
    base = tile_id * 16
    rows = []
    for y in range(8):
        src_y = 7 - y if flip_y else y
        p0 = chr4k[base + src_y]
        p1 = chr4k[base + 8 + src_y]
        row = []
        for x in range(8):
            src_x = 7 - x if flip_x else x
            shift = 7 - src_x
            row.append(((p0 >> shift) & 1) | (((p1 >> shift) & 1) << 1))
        rows.append(row)
    return rows


def make_palette_strip(chr4k, palette_ram, master, palette_offset):
    """Build a 2048x8 RGBA PNG strip with 256 transparent-background 8x8 frames."""
    strip = Image.new("RGBA", (256 * 8, 8), (0, 0, 0, 0))
    px = strip.load()
    for tile_id in range(256):
        rows = tile_rows(chr4k, tile_id)
        for y, row in enumerate(rows):
            for x, color_index in enumerate(row):
                # NES background/sprite color index 0 is transparent over the universal backdrop.
                if color_index:
                    rgb = master[palette_ram[palette_offset + color_index] & 0x3F]
                    px[tile_id * 8 + x, y] = tuple(rgb) + (255,)
    return strip


def compose_obj_16(obj_chr, palette_ram, master, palette_id, first_tile):
    """Compose four row-major object CHR tiles into one transparent 16x16 frame."""
    palette_offset = 16 + palette_id * 4
    image = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = image.load()
    for dy, row_offset in ((0, 0), (8, 2)):
        for dx, col_offset in ((0, 0), (8, 1)):
            tile_id = first_tile + row_offset + col_offset
            rows = tile_rows(obj_chr, tile_id)
            for y, row in enumerate(rows):
                for x, color_index in enumerate(row):
                    if color_index:
                        rgb = master[palette_ram[palette_offset + color_index] & 0x3F]
                        px[dx + x, dy + y] = tuple(rgb) + (255,)
    return image


def make_obj_strip(obj_chr, palette_ram, master, palette_id, first_tiles):
    """Make a horizontal strip from 16x16 2x2 CHR tile groups."""
    strip = Image.new("RGBA", (len(first_tiles) * 16, 16), (0, 0, 0, 0))
    for frame_id, tile_id in enumerate(first_tiles):
        frame = compose_obj_16(obj_chr, palette_ram, master, palette_id, tile_id)
        strip.paste(frame, (frame_id * 16, 0))
    return strip


def make_goomba_strip(obj_chr, palette_ram, master):
    """Compose the original 16x16 Goomba in its two horizontal orientations."""
    right = compose_obj_16(obj_chr, palette_ram, master, 3, 0x70)
    left = right.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    strip = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    strip.paste(right, (0, 0))
    strip.paste(left, (16, 0))
    return strip


def make_mushroom_strip(obj_chr, palette_ram, master):
    """Original power-up mushroom in red (palette 2) and 1-up green (palette 1)."""
    strip = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    strip.paste(compose_obj_16(obj_chr, palette_ram, master, 2, 0x78), (0, 0))
    strip.paste(compose_obj_16(obj_chr, palette_ram, master, 1, 0x78), (16, 0))
    return strip


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    state = level_video_state()
    assets = {}

    for prefix, chr_key, palette_offset in (
        ("bg", "bg_chr", 0),
        ("obj", "obj_chr", 16),
    ):
        for palette_id in range(4):
            name = f"spr_w1_{prefix}_pal{palette_id}"
            image = make_palette_strip(
                state[chr_key], state["palette"], state["master"],
                palette_offset + palette_id * 4,
            )
            assert image.mode == "RGBA" and image.size == (2048, 8)
            path = OUT_DIR / f"{name}.png"
            image.save(path)
            assets[name] = {
                "file": f"assets/{path.name}",
                "size_px": [2048, 8],
                "subimages": 256,
                "frame_size_px": [8, 8],
                "frame_order": "CHR tile IDs 0x00..0xFF, left to right",
                "pattern_table": "$1000" if prefix == "bg" else "$0000",
                "palette": palette_id,
            }

    goomba = make_goomba_strip(state["obj_chr"], state["palette"], state["master"])
    assert goomba.mode == "RGBA" and goomba.size == (32, 16)
    goomba.save(OUT_DIR / "spr_w1_goomba.png")
    assets["spr_w1_goomba"] = {
        "file": "assets/spr_w1_goomba.png",
        "size_px": [32, 16],
        "subimages": 2,
        "frame_size_px": [16, 16],
        "frame_order": ["right-facing", "left-facing"],
        "source_chr_tiles": ["0x70", "0x71", "0x72", "0x73"],
        "sprite_palette": 3,
    }

    mushroom = make_mushroom_strip(state["obj_chr"], state["palette"], state["master"])
    assert mushroom.mode == "RGBA" and mushroom.size == (32, 16)
    mushroom.save(OUT_DIR / "spr_w1_mushroom.png")
    assets["spr_w1_mushroom"] = {
        "file": "assets/spr_w1_mushroom.png",
        "size_px": [32, 16],
        "subimages": 2,
        "frame_size_px": [16, 16],
        "frame_order": ["red power-up", "green 1-up"],
        "source_chr_tiles": ["0x78", "0x79", "0x7A", "0x7B"],
        "sprite_palettes": {"red": 2, "green": 1},
    }

    # The recreation's Koopa enemies use the original green-turtle CHR tiles and palette.
    koopa = make_obj_strip(state["obj_chr"], state["palette"], state["master"], 1, [0x90])
    koopa_left = koopa.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    koopa_strip = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    koopa_strip.paste(koopa.crop((0, 0, 16, 16)), (0, 0))
    koopa_strip.paste(koopa_left.crop((0, 0, 16, 16)), (16, 0))
    assert koopa_strip.mode == "RGBA" and koopa_strip.size == (32, 16)
    koopa_strip.save(OUT_DIR / "spr_w1_koopa.png")
    assets["spr_w1_koopa"] = {
        "file": "assets/spr_w1_koopa.png",
        "size_px": [32, 16],
        "subimages": 2,
        "frame_size_px": [16, 16],
        "frame_order": ["right-facing", "left-facing"],
        "source_chr_tiles": ["0x90", "0x91", "0x92", "0x93"],
        "sprite_palette": 1,
    }

    manifest = {
        "package": "World 1-1 authentic CHR graphics",
        "source": "Super Mario Bros. local ROM; extracted from live World 1-1 CHR/palette state in FCEUX",
        "engine": "GameMaker Studio 1.4.1760 sprite resources; 8x8 pixels; no smoothing",
        "assets": assets,
        "world1_tiles": {
            "ground_palette": 1,
            "ground_16x16_chr": ["0xB4", "0xB5", "0xB6", "0xB7"],
            "brick_palette": 1,
            "brick_16x16_chr": ["0x45", "0x45", "0x47", "0x47"],
            "used_block_palette": 3,
            "used_block_16x16_chr": ["0x57", "0x58", "0x59", "0x5A"],
            "question_palette": 3,
            "question_16x16_chr": ["0x53", "0x54", "0x55", "0x56"],
            "pipe_palette": 0,
            "pipe_top_chr_rows": [["0x60", "0x61", "0x62", "0x63"], ["0x64", "0x65", "0x66", "0x67"]],
            "pipe_body_chr_rows": [["0x68", "0x69", "0x26", "0x6A"], ["0x68", "0x69", "0x26", "0x6A"]],
        },
        "rom_rgb_palette": {
            f"0x{i:02X}": list(state["master"][i]) for i in (0x0F, 0x17, 0x1A, 0x22, 0x27, 0x29, 0x30, 0x36)
        },
    }
    (OUT_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(assets)} sprites and manifest to {OUT_DIR}")


if __name__ == "__main__":
    main()
