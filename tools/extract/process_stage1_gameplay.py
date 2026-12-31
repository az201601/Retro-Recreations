#!/usr/bin/env python3
"""Extract the first 256x240 Scene 1 gameplay screen from FCEUX captures.

Usage:
    python3 process_stage1_gameplay.py <canonical_capture_dir> <output_dir>

The input is the canonical capture produced with the instrumented FCEUX build:
it contains `idle_000`, `left_000` ... `attack_015`, and `long_093` ...
`long_109` screen/render pairs plus `state.log`.  The output is deliberately
limited to this one screen: three clean background/fire phases and a pair of
transparent Leonardo atlases.  Raw captures remain outside the repository.

The render probe's appended background buffer is decoded with the FCEUX
palette.  Sprite pixels are reconstructed from the OAM line buffers and checked
against the captured screen.  A frame is rejected if a sprite pixel is missing,
wrong, or if an unexplained pixel occurs inside its tight sprite rectangle.
"""

import json
import re
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

CELL_W = 80
CELL_H = 80
ANCHOR_X = 40
ANCHOR_Y = 64
RENDER_SIZE = 188624
BACKGROUND_OFFSET = 127184

# Each atlas cell has the same anchor.  `dx`/`dy` below are measured from the
# ROM object position to the tight sprite rectangle; the processor stores them
# in the manifest and normalizes every frame into the same 80x80 cell.
FRAME_SPECS = [
    ("idle", "idle_000", "left_000"),
    ("walk_0", "right_001", "left_001"),
    ("walk_1", "right_010", "left_010"),
    ("walk_2", "right_019", "left_019"),
    ("jump_0", "jump_020", "mirror"),
    ("jump_1", "jump_030", "mirror"),
    ("jump_2", "jump_040", "mirror"),
    ("jump_3", "jump_050", "mirror"),
    ("attack_0", "attack_005", "mirror"),
    ("attack_1", "attack_010", "mirror"),
    ("attack_2", "attack_015", "mirror"),
]
BACKGROUND_SPECS = [
    ("long_093", "bg_stage1_screen1_0.png"),
    ("long_101", "bg_stage1_screen1_1.png"),
    ("long_109", "bg_stage1_screen1_2.png"),
]


def read_palette(path):
    colors = {}
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) != 2 or not re.fullmatch(r"[0-9a-fA-F]{2}", parts[0]):
            continue
        if not re.fullmatch(r"#[0-9a-fA-F]{6}", parts[1]):
            raise ValueError(f"invalid palette line: {line!r}")
        colors[int(parts[0], 10)] = tuple(
            int(parts[1][i:i + 2], 16) for i in (1, 3, 5)
        )
    if set(colors) != set(range(64)):
        raise ValueError(f"{path}: expected all 64 palette entries")
    return [colors[i] for i in range(64)]


def load_render(path):
    data = path.read_bytes()
    if len(data) != RENDER_SIZE:
        raise ValueError(f"{path}: expected {RENDER_SIZE} bytes, got {len(data)}")
    offset = 0

    def take(size):
        nonlocal offset
        result = data[offset:offset + size]
        offset += size
        return result

    render = {
        "seen": take(8192),
        "lo": take(8192),
        "hi": take(8192),
        "raw": struct.unpack("<8192I", take(32768)),
        "oam": take(61440),
        "valid": take(240),
        "ctrl": take(240),
        "mask": take(240),
        "pal": take(7680),
        "bg": take(61440),
    }
    return render


def decode_background(render, palette):
    raw = render["bg"]
    pixels = np.array([palette[value & 0x3F] for value in raw], dtype=np.uint8)
    return pixels.reshape(240, 256, 3)


def parse_states(path):
    states = {}
    pattern = re.compile(
        r"enabled=(.*?) x=(.*?) y=(.*?) health=(.*?) anim=(.*?) "
        r"sec=(.*?) tert=(.*?) attr=(.*?) order=(.*)"
    )
    for line in path.read_text().splitlines():
        match = re.match(r"(\S+) (\d+) ", line)
        values = pattern.search(line)
        if not match or not values:
            continue
        state = {}
        for key, value in zip(
            ("enabled", "x", "y", "health", "anim", "sec", "tert", "attr", "order"),
            values.groups(),
        ):
            state[key] = [int(item, 16) for item in value.split(",")]
        states[(match.group(1), int(match.group(2)))] = state
    return states


def extract_player(capture, tag, states, palette):
    sequence, number = tag.rsplit("_", 1)
    index = int(number)
    state = states[(sequence, index)]
    render = load_render(capture / f"{tag}_render.bin")
    screen = Image.open(capture / f"{tag}_screen.ppm").convert("RGB")
    if screen.size != (256, 240):
        raise ValueError(f"{tag}: expected a 256x240 screen")

    # Slot 0 is Leonardo in these controlled captures.  Palette 3 is the
    # enemy/shadow palette and is excluded here.
    tiles = []
    for sprite_index in range(64):
        y, tile, attr, x = render["oam"][sprite_index * 4:sprite_index * 4 + 4]
        if y >= 240 or y == 255 or x >= 256:
            continue
        if (attr & 3) != 3 and y < state["y"][0]:
            tiles.append(sprite_index)
    if not tiles:
        raise ValueError(f"{tag}: no Leonardo OAM sprites found")

    min_x = min(render["oam"][index * 4 + 3] for index in tiles)
    max_x = max(render["oam"][index * 4 + 3] + 8 for index in tiles)
    min_y = min(render["oam"][index * 4] + 1 for index in tiles)
    max_y = max(render["oam"][index * 4] + 17 for index in tiles)
    image = Image.new("RGBA", (max_x - min_x, max_y - min_y), (0, 0, 0, 0))
    pixels = image.load()
    records = []
    missing = []

    # OAM Y is one pixel above the visible line.  The per-line OAM copy is
    # checked so a sprite which moved during rendering is not assembled from
    # inconsistent tile data.
    for sprite_index in sorted(tiles, reverse=True):
        y, tile, attr, x = render["oam"][sprite_index * 4:sprite_index * 4 + 4]
        for row in range(16):
            line = y + row
            if not 0 <= line < 240:
                continue
            line_oam = render["oam"][line * 256:(line + 1) * 256]
            line_values = line_oam[sprite_index * 4:sprite_index * 4 + 4]
            if tuple(line_values) != (y, tile, attr, x):
                continue
            control = render["ctrl"][line]
            if control & 0x20:
                address = ((tile & 1) << 12) + ((tile & 0xFE) << 4)
            else:
                address = (tile << 4) + (
                    (control & 8 & (((control & 0x20) ^ 0x20) >> 2)) << 9
                )
            if attr & 0x80:
                address += 7 - row
                address += (control & 0x20) >> 1
                address -= row & 8
            else:
                address += row
                address += row & 8
            address &= 0x1FFF
            if not render["seen"][address]:
                missing.append((sprite_index, row, address))
                continue
            low = render["lo"][address]
            high = render["hi"][address]
            for column in range(8):
                bit = column if attr & 0x40 else 7 - column
                value = ((low >> bit) & 1) | (((high >> bit) & 1) << 1)
                if not value:
                    continue
                screen_x = x + column
                screen_y = y + 1 + row
                if not (0 <= screen_x - min_x < image.width and
                        0 <= screen_y - min_y < image.height):
                    continue
                palette_index = 0x10 + (attr & 3) * 4 + value
                color = palette[render["pal"][line * 32 + palette_index] & 0x3F]
                pixels[screen_x - min_x, screen_y - min_y] = (*color, 255)
                records.append((screen_x, screen_y, color))

    if missing:
        raise ValueError(f"{tag}: {len(missing)} sprite pixels were not captured")
    bad = [
        (x, y, color) for x, y, color in records
        if not (0 <= x < 256 and 0 <= y < 240) or screen.getpixel((x, y)) != color
    ]
    if bad:
        raise ValueError(f"{tag}: {len(bad)} reconstructed sprite pixels differ")

    # Ensure the tight rectangle does not hide an unexplained screen/background
    # difference.  Differences outside this rectangle can be other game objects.
    background = decode_background(render, palette)
    background_image = Image.fromarray(background)
    unexplained = 0
    for y in range(image.height):
        for x in range(image.width):
            if image.getpixel((x, y))[3] == 0:
                screen_x = min_x + x
                screen_y = min_y + y
                if (0 <= screen_x < 256 and 0 <= screen_y < 240 and
                        screen.getpixel((screen_x, screen_y)) !=
                        background_image.getpixel((screen_x, screen_y))):
                    unexplained += 1
    if unexplained:
        raise ValueError(f"{tag}: {unexplained} unexplained pixels in sprite rectangle")

    metadata = {
        "source": tag,
        "box": [min_x, min_y, max_x, max_y],
        "size": list(image.size),
        "dx": min_x - state["x"][0],
        "dy": min_y - state["y"][0],
        "state_x": state["x"][0],
        "state_y": state["y"][0],
        "opaque_pixels": len(records),
    }
    return image, metadata


def normalized_cell(image, metadata):
    cell = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    x = ANCHOR_X + metadata["dx"]
    y = ANCHOR_Y + metadata["dy"]
    if x < 0 or y < 0 or x + image.width > CELL_W or y + image.height > CELL_H:
        raise ValueError(f"{metadata['source']}: sprite does not fit the atlas cell")
    cell.paste(image, (x, y), image)
    return cell


def mirrored_source(image, metadata):
    mirrored = ImageOps.mirror(image)
    mirrored_metadata = dict(metadata)
    mirrored_metadata["dx"] = -metadata["dx"] - image.width
    mirrored_metadata["source"] = "mirror:" + metadata["source"]
    return mirrored, mirrored_metadata


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    capture = Path(sys.argv[1])
    output = Path(sys.argv[2])
    output.mkdir(parents=True, exist_ok=True)
    palette = read_palette(output / "palette_nes.txt")
    states = parse_states(capture / "state.log")

    # All three plates must have exactly the same HUD and room.  Only the fire
    # region is allowed to change; this prevents a corrupted later capture from
    # becoming a background asset.
    reference = decode_background(load_render(capture / "idle_000_render.bin"), palette)
    backgrounds = []
    background_manifest = []
    for tag, filename in BACKGROUND_SPECS:
        plate = decode_background(load_render(capture / f"{tag}_render.bin"), palette)
        if not np.array_equal(plate[:190], reference[:190]):
            raise ValueError(f"{tag}: HUD/room differs from the first-screen reference")
        backgrounds.append(plate)
        Image.fromarray(plate).save(output / filename, optimize=True)
        background_manifest.append({"source": tag, "file": filename})
    if len({plate.tobytes() for plate in backgrounds}) != 3:
        raise ValueError("the three fire phases are not distinct")

    right_atlas = Image.new("RGBA", (CELL_W * len(FRAME_SPECS), CELL_H), (0, 0, 0, 0))
    left_atlas = Image.new("RGBA", right_atlas.size, (0, 0, 0, 0))
    frame_manifest = []
    for index, (name, right_tag, left_tag) in enumerate(FRAME_SPECS):
        right_image, right_metadata = extract_player(capture, right_tag, states, palette)
        right_cell = normalized_cell(right_image, right_metadata)
        right_atlas.paste(right_cell, (index * CELL_W, 0))

        if left_tag == "mirror":
            left_image, left_metadata = mirrored_source(right_image, right_metadata)
            left_source = "mirror:" + right_tag
        else:
            left_image, left_metadata = extract_player(capture, left_tag, states, palette)
            left_source = left_tag
        left_cell = normalized_cell(left_image, left_metadata)
        left_atlas.paste(left_cell, (index * CELL_W, 0))
        frame_manifest.append({
            "index": index,
            "name": name,
            "right_source": right_tag,
            "left_source": left_source,
            "right_dx": right_metadata["dx"],
            "right_dy": right_metadata["dy"],
            "left_dx": left_metadata["dx"],
            "left_dy": left_metadata["dy"],
        })

    right_atlas.save(output / "spr_stage1_leo_right.png", optimize=True)
    left_atlas.save(output / "spr_stage1_leo_left.png", optimize=True)
    manifest = {
        "screen": {"width": 256, "height": 240},
        "atlas": {
            "cell_width": CELL_W,
            "cell_height": CELL_H,
            "anchor_x": ANCHOR_X,
            "anchor_y": ANCHOR_Y,
            "right_sprite": "spr_stage1_leo_right",
            "left_sprite": "spr_stage1_leo_left",
        },
        "fire_phase_frames": 8,
        "backgrounds": background_manifest,
        "frames": frame_manifest,
    }
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Wrote {len(backgrounds)} backgrounds and {len(FRAME_SPECS)} frames per direction")
    print(f"Atlas size: {right_atlas.width}x{right_atlas.height}; all source checks passed")


if __name__ == "__main__":
    main()
