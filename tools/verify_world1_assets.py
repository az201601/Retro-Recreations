#!/usr/bin/env python3
"""Verify the World 1-1 sprite strips against live ROM CHR and FCEUX pixels."""

import sys
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

from tools.export_world1_assets import (  # noqa: E402
    OUT_DIR,
    level_video_state,
    make_goomba_strip,
    make_mushroom_strip,
    make_obj_strip,
    make_palette_strip,
)
from tools.fceux_client import DEFAULT_ROM, FCEUX  # noqa: E402

def pixels_differ(image_a, image_b):
    a = image_a.convert("RGBA")
    b = image_b.convert("RGBA")
    if a.size != b.size:
        return max(a.width, b.width) * max(a.height, b.height)
    a_bytes = a.tobytes()
    b_bytes = b.tobytes()
    return sum(a_bytes[i:i + 4] != b_bytes[i:i + 4] for i in range(0, len(a_bytes), 4))


def tilemap_image(bg_strips, tile_rows, palette_id, sky, size):
    image = Image.new("RGBA", size, sky)
    for ty, row in enumerate(tile_rows):
        for tx, tile_id in enumerate(row):
            if tile_id is None:
                continue
            strip = bg_strips[palette_id]
            cell = strip.crop((tile_id * 8, 0, tile_id * 8 + 8, 8))
            image.alpha_composite(cell, (tx * 8, ty * 8))
    return image


def check_render(name, rendered, reference, xy):
    x, y = xy
    crop = reference.crop((x, y, x + rendered.width, y + rendered.height)).convert("RGBA")
    diff = pixels_differ(rendered, crop)
    print(f"{name}: {diff} pixel differences")
    if diff:
        raise AssertionError(f"{name} does not match the original FCEUX background")


def capture_world_reference(path, route):
    """Capture a background-only ROM frame at the start, block group, hit block, or pipe."""
    with FCEUX(DEFAULT_ROM) as emu:
        emu.step(200)
        emu.step_pad(1, ["START"])
        emu.pad(0)
        emu.step(180)
        if route == "blocks":
            for _ in range(2):
                emu.step_pad(16, ["RIGHT", "B"])
                emu.step_pad(24, ["RIGHT", "B", "A"])
                emu.step_pad(12, ["RIGHT", "B"])
            emu.step_pad(16, ["RIGHT", "B"])
        elif route == "pipe":
            for _ in range(4):
                emu.step_pad(16, ["RIGHT", "B"])
                emu.step_pad(24, ["RIGHT", "B", "A"])
                emu.step_pad(12, ["RIGHT", "B"])
            emu.step_pad(16, ["RIGHT", "B"])
        elif route == "used_block":
            # Run beneath the first question block, hit it, then let its used tile settle.
            emu.step_pad(143, ["RIGHT"])
            emu.step_pad(8, ["RIGHT"])
            emu.step_pad(22, ["RIGHT", "A"])
            emu.pad(0)
            emu.step(60)
        elif route != "start":
            raise ValueError(route)
        # Preserve the same rendered-frame cadence used by the checked-in reference captures.
        emu.render_planes(bg=True, spr=True)
        emu.step(1)
        emu.render_planes(bg=True, spr=False)
        emu.step(1)
        camera = emu.ram_byte(0x071A) * 256 + emu.ram_byte(0x071C)
        emu.screenshot(str(path))
        live_state = {
            "bg_chr": bytes(emu.ppu_read(0x1000, 0x1000)),
            "palette": emu.palette(),
            "master": emu.pal_master(),
        }
    return Image.open(path).convert("RGBA"), camera, live_state


def main():
    state = level_video_state()
    bg_strips = {}
    for palette_id in range(4):
        name = f"spr_w1_bg_pal{palette_id}"
        image = Image.open(OUT_DIR / f"{name}.png").convert("RGBA")
        assert image.size == (2048, 8), (name, image.size)
        expected = make_palette_strip(state["bg_chr"], state["palette"], state["master"], palette_id * 4)
        diff = pixels_differ(image, expected)
        assert diff == 0, f"{name} differs from the live CHR/palette decode by {diff} pixels"
        bg_strips[palette_id] = image
        print(f"{name}: 256 CHR frames verified")

    for palette_id in range(4):
        name = f"spr_w1_obj_pal{palette_id}"
        image = Image.open(OUT_DIR / f"{name}.png").convert("RGBA")
        assert image.size == (2048, 8), (name, image.size)
        expected = make_palette_strip(
            state["obj_chr"], state["palette"], state["master"], 16 + palette_id * 4
        )
        diff = pixels_differ(image, expected)
        assert diff == 0, f"{name} differs from the live CHR/palette decode by {diff} pixels"
        print(f"{name}: 256 CHR frames verified")

    expected_sprites = {
        "spr_w1_goomba.png": make_goomba_strip(state["obj_chr"], state["palette"], state["master"]),
        "spr_w1_mushroom.png": make_mushroom_strip(state["obj_chr"], state["palette"], state["master"]),
    }
    koopa = make_obj_strip(state["obj_chr"], state["palette"], state["master"], 1, [0x90])
    koopa_strip = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    koopa_strip.paste(koopa, (0, 0))
    koopa_strip.paste(koopa.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (16, 0))
    expected_sprites["spr_w1_koopa.png"] = koopa_strip
    for filename, expected in expected_sprites.items():
        image = Image.open(OUT_DIR / filename).convert("RGBA")
        diff = pixels_differ(image, expected)
        assert diff == 0, f"{filename} differs from its ROM CHR composition by {diff} pixels"
        print(f"{filename}: composed CHR frames verified")

    # Fresh FCEUX frames verify exact world tiles and opening scenery.
    capture_dir = REPO / "captures" / "world1_scratch"
    reference, _, _ = capture_world_reference(capture_dir / "verify_world1_start.png", "start")
    blocks_reference, blocks_camera, blocks_state = capture_world_reference(
        capture_dir / "verify_world1_blocks.png", "blocks"
    )
    pipe_reference, pipe_camera, _ = capture_world_reference(
        capture_dir / "verify_world1_pipe.png", "pipe"
    )
    used_reference, used_camera, used_state = capture_world_reference(
        capture_dir / "verify_world1_used_block.png", "used_block"
    )
    sky = tuple(state["master"][state["palette"][0] & 0x3F]) + (255,)
    blocks_sky = tuple(blocks_state["master"][blocks_state["palette"][0] & 0x3F]) + (255,)
    used_sky = tuple(used_state["master"][used_state["palette"][0] & 0x3F]) + (255,)

    check_render(
        "ground tile",
        tilemap_image(bg_strips, [[180, 181], [182, 183]], 1, sky, (16, 16)),
        reference,
        (0, 208),
    )
    hill_large = [
        [None, None, None, None, 49, 50, None, None, None, None],
        [None, None, None, 48, 38, 52, 51, None, None, None],
        [None, None, 48, 38, 38, 38, 38, 51, None, None],
        [None, 48, 38, 52, 38, 38, 52, 38, 51, None],
        [48, 38, 38, 38, 38, 38, 38, 38, 38, 51],
    ]
    check_render(
        "opening hill",
        tilemap_image(bg_strips, hill_large, 0, sky, (80, 40)),
        reference,
        (0, 168),
    )
    bush = [
        [None, 54, 55, 54, 55, 54, 55, None],
        [53, 37, 37, 37, 37, 37, 37, 56],
    ]
    check_render(
        "opening bush",
        tilemap_image(bg_strips, bush, 0, sky, (64, 16)),
        reference,
        (184, 192),
    )
    cloud = [
        [None, 54, 55, None],
        [53, 37, 37, 56],
        [57, 58, 59, 60],
    ]
    check_render(
        "opening cloud",
        tilemap_image(bg_strips, cloud, 2, sky, (32, 24)),
        reference,
        (136, 48),
    )
    check_render(
        "brick block",
        tilemap_image(bg_strips, [[69, 69], [71, 71]], 1, sky, (16, 16)),
        blocks_reference,
        (320 - blocks_camera + 2, 144),
    )
    blocks_pal3 = make_palette_strip(
        blocks_state["bg_chr"], blocks_state["palette"], blocks_state["master"], 12
    )
    check_render(
        "question block",
        tilemap_image({3: blocks_pal3}, [[83, 84], [85, 86]], 3, blocks_sky, (16, 16)),
        blocks_reference,
        (256 - blocks_camera + 2, 144),
    )
    used_pal3 = make_palette_strip(
        used_state["bg_chr"], used_state["palette"], used_state["master"], 12
    )
    check_render(
        "used block",
        tilemap_image({3: used_pal3}, [[87, 88], [89, 90]], 3, used_sky, (16, 16)),
        used_reference,
        (256 - used_camera, 144),
    )
    pipe = [
        [96, 97, 98, 99],
        [100, 101, 102, 103],
        [104, 105, 38, 106],
        [104, 105, 38, 106],
    ]
    check_render(
        "pipe",
        tilemap_image(bg_strips, pipe, 0, sky, (32, 32)),
        pipe_reference,
        (448 - pipe_camera + 2, 176),
    )
    print("World 1-1 ROM-derived assets match the CHR data and FCEUX references.")


if __name__ == "__main__":
    main()
