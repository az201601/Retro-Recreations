#!/usr/bin/env python3
"""Export scale-1 NES-accurate PNG sprites and manifest for the Kiwi Edition title screen.

Sources:
  - BG background (with copyright, cursor, and shimmering coin tile cells cleared to sky 0x24)
    comes straight from FCEUX's live nametable, BG CHR $1000, BG palettes, and master RGB palette.
  - Standing Mario comes from SPR CHR $0000 and SPR palette 0 (verified against FCEUX OAM render).
  - Mushroom cursor comes from BG tile 0xCE in BG palette 1.
  - Coin strip has 4 subimages (8x8 each, 32x8 total): 0..2 for title shimmer, 3 for lives card.
  - Font strip has 64 subimages (8x8 each, 512x8 total):
      0..9   '0'..'9' (BG tiles 0x00..0x09)
      10..35 'A'..'Z' (BG tiles 0x0A..0x23)
      36..61 'a'..'z' (custom 8x8 lowercase, baseline row 6)
      62     '-'      (BG tile 0x28)
      63     x-mult   (BG tile 0x29) -- drawn by index 63 in GML so scripts stay pure ASCII.

Outputs are written to title_screen/assets/ and title_screen/manifest.json (NO .gmx files).
"""

import json
import sys
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

from tools import title_render as tr  # noqa: E402
from tools import title_font as tf  # noqa: E402
OUT_DIR = REPO / "title_screen" / "assets"

EDITION_TEXT = "Kiwi Edition"
EDITION_CX = 168          # board right-side slot center (between SUPER end x=127 and inner border ~x=208)
EDITION_Y_TOP = 49        # 7px lowercase cap band centered in SUPER face band (y=40..63)


def build_font_strip(pm):
    bg_chr = tf.load_chr_bytes()[0x1000:0x2000]  # ROM BG pattern table $1000 (verified == FCEUX VRAM)
    white = tuple(pm[0x30]) + (255,)             # NES $30 white (255,255,255)
    strip = Image.new("RGBA", (64 * 8, 8), (0, 0, 0, 0))
    px = strip.load()
    for idx, ch in enumerate(tr.SMB_FONT_ORDER):
        if ch == "MULT":
            rows = tr.tile_c(bg_chr, 0x29)
            lit = [[1 if rows[y][x] == 1 else 0 for x in range(8)] for y in range(8)]
        elif ch == "-":
            rows = tr.tile_c(bg_chr, 0x28)
            lit = [[1 if rows[y][x] == 1 else 0 for x in range(8)] for y in range(8)]
        elif ("0" <= ch <= "9") or ("A" <= ch <= "Z"):
            tid = (ord(ch) - ord("0")) if ch.isdigit() else (0x0A + (ord(ch) - ord("A")))
            rows = tr.tile_c(bg_chr, tid)
            for y in range(8):
                for x in range(8):
                    # ROM font tiles 0x00..0x23 and 0x28/0x29 only use c=0 and c=1 (assert it)
                    assert rows[y][x] in (0, 1), f"Unexpected c={rows[y][x]} in tile {hex(tid)} ({ch})"
            lit = rows
        else:
            assert "a" <= ch <= "z", ch
            lit = tf.get_bitmap(ch)  # 8x8 0/1 matrix from LOWER_GLYPHS
        assert len(lit) == 8 and all(len(r) == 8 for r in lit)
        for y in range(8):
            for x in range(8):
                if lit[y][x]:
                    px[idx * 8 + x, y] = white
    return strip


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    st = tr.fetch_title_state()
    cs = tr.fetch_card_state(k=40)
    pm = st["pm"]

    # 1. Background sprite (256x240 RGB)
    bg_title = tr.make_bg_title(st)
    assert bg_title.mode == "RGB" and bg_title.size == (256, 240)
    bg_title.save(OUT_DIR / "spr_bg_title.png")

    # 2. Standing Mario (16x16 RGBA, 1 subimage)
    mario = tr.make_mario_stand(st)
    mario.save(OUT_DIR / "spr_mario_stand.png")

    # 3. Mushroom cursor (8x8 RGBA, 1 subimage)
    cursor = tr.make_cursor(st)
    cursor.save(OUT_DIR / "spr_cursor.png")

    # 4. Coin strip (32x8 RGBA -> 4 subimages of 8x8)
    coins = tr.make_coin_frames(st, card_pal=cs["pal"])
    assert len(coins) == 4 and all(c.size == (8, 8) and c.mode == "RGBA" for c in coins)
    coin_strip = Image.new("RGBA", (32, 8), (0, 0, 0, 0))
    for i, c in enumerate(coins):
        coin_strip.paste(c, (i * 8, 0))
    coin_strip.save(OUT_DIR / "spr_coin.png")

    # 5. Font strip (512x8 RGBA -> 64 subimages of 8x8)
    font_strip = build_font_strip(pm)
    font_strip.save(OUT_DIR / "spr_smb_font.png")

    # 6. Edition tag sprite ("Kiwi Edition", peach face + 1px black shadow on alpha)
    peach_rgb = tuple(pm[0x36])  # (255,190,178)
    tag_im, lx_off, ty_off = tr.layout_overlay_image(EDITION_TEXT, peach_rgb, shadow=True)
    _, w_txt = tf.layout_text(EDITION_TEXT)
    tag_draw_x = (EDITION_CX - (w_txt // 2)) - lx_off
    tag_draw_y = EDITION_Y_TOP - ty_off
    tag_im.save(OUT_DIR / "spr_title_edition.png")
    # Verify drawn lit+shadow bounding box matches the approved Option A preview (135,49)-(202,56):
    x1_box = tag_draw_x + tag_im.width - 1
    y1_box = tag_draw_y + tag_im.height - 1
    print(f"Edition tag '{EDITION_TEXT}': image {tag_im.size}, draw at ({tag_draw_x},{tag_draw_y}), box=({tag_draw_x},{tag_draw_y})..({x1_box},{y1_box})")
    assert (tag_draw_x, tag_draw_y, x1_box, y1_box) == (135, 49, 202, 56), (tag_draw_x, tag_draw_y, x1_box, y1_box)

    # 7. Credit sprite ("A Fan Project by KiwiTasticStreamer", white on alpha)
    cred_im, cred_x, cred_y = tr.make_credit_sprite(tr.CREDIT_TEXT)
    # make_credit_sprite uses (255,255,255); check it equals pm[0x30] and pm[0x0F] is (0,0,0)
    assert tuple(pm[0x30]) == (255, 255, 255) and tuple(pm[0x0F]) == (0, 0, 0)
    cred_im.save(OUT_DIR / "spr_title_credit.png")
    print(f"Credit sprite: image {cred_im.size}, draw at ({cred_x},{cred_y})")
    assert (cred_x, cred_y, cred_im.size) == (13, 123, (230, 8)), (cred_x, cred_y, cred_im.size)

    # Verify NES master RGB hex table for README / manifest
    def hexs(idx):
        r, g, b = pm[idx]
        return f"#{r:02X}{g:02X}{b:02X}", [r, g, b]

    nes_rgb_table = {}
    for idx, name in [
        (0x0F, "black_0F"), (0x00, "grey_00"), (0x22, "sky_22"), (0x30, "white_30"),
        (0x36, "logo_peach_36"), (0x17, "brown_17"), (0x27, "coin_orange_27"),
        (0x07, "coin_dark_07"), (0x16, "mario_red_16"), (0x18, "mario_hair_18"),
        (0x29, "hill_light_29"), (0x1A, "hill_green_1A"), (0x1C, "card_coin_rim_1C"),
    ]:
        hx, rgb = hexs(idx)
        nes_rgb_table[name] = {"nes_index": f"0x{idx:02X}", "hex": hx, "rgb": rgb}

    manifest = {
        "project": "Super Mario Bros. - Kiwi Edition title screen (GMS 1.4.1760 recreation)",
        "engine": "GameMaker Studio 1.4.1760 (legacy GML; no .gmx files; draw_sprite-based)",
        "room": {
            "suggested_name": "rm_title",
            "width": 256,
            "height": 240,
            "room_speed": 60,
            "ntsc_reference_fps": 60.0988,
            "controller_instance_pos": [0, 0],
            "integer_scale_presets": {"2x": [512, 480], "3x": [768, 720]},
        },
        "strings": {
            "removed_copyright_tiles": "ty=15 (y=120..127), tx=13..26 (x=104..215) cleared to sky tile 0x24",
            "edition_text": EDITION_TEXT,
            "credit_text": tr.CREDIT_TEXT,
        },
        "layout_positions": {
            "title_draw_order": [
                "draw_sprite(spr_bg_title, 0, 0, 0);",
                f"draw_sprite(spr_coin, coin_sub, 88, 24);",
                "draw_sprite(spr_mario_stand, 0, 40, 193);  // on title idle and sk=0 only (hidden on sk=1..2)",
                "draw_sprite(spr_cursor, 0, 72, 144 + 16 * menu_index);",
                f"draw_sprite(spr_title_edition, 0, {tag_draw_x}, {tag_draw_y});",
                f"draw_sprite(spr_title_credit, 0, {cred_x}, {cred_y});"
            ],
            "mario_title_top_left": [40, 193],
            "mario_card_top_left": [96, 105],
            "cursor_x": 72,
            "cursor_y_1p": 144,
            "cursor_y_2p": 160,
            "menu_text_y": {"1 PLAYER GAME": 144, "2 PLAYER GAME": 160, "note": "Baked into spr_bg_title at authentic positions (x=88..191)."},
            "hud_baked_in_spr_bg_title": "MARIO (24,16), 000000 (24,24), x(96,24) & 00 (104,24), WORLD (144,16), 1-1 (152,24), TIME (200,16, blank digits), TOP- 000000 (96,184 & 136,184)",
            "coin_draw_pos": [88, 24],
            "edition_sprite_draw_pos": [tag_draw_x, tag_draw_y],
            "credit_sprite_draw_pos": [cred_x, cred_y],
            "intro_card_black_fill_rgb": [0, 0, 0],
            "intro_card_sky_flash_rgb": list(pm[0x22]),
        },
        "assets": {
            "spr_bg_title": {
                "file": "assets/spr_bg_title.png",
                "import_as": "Sprite (Load Sprite, 1 frame)",
                "size_px": [256, 240],
                "subimages": 1,
                "origin": "Top Left (0, 0)",
                "contents": "Sky, signboard SUPER MARIO BROS., menu text 1P/2P, TOP- 000000, HUD labels/numbers, hills, bush, ground. Omits copyright, mushroom cursor, standing Mario, coin icon tile, edition tag, credit."
            },
            "spr_mario_stand": {
                "file": "assets/spr_mario_stand.png",
                "import_as": "Sprite (Load Sprite, 1 frame)",
                "size_px": [16, 16],
                "subimages": 1,
                "origin": "Top Left (0, 0)",
                "transparent_pixels": True,
                "colors": {
                    "c1 red": hexs(0x16), "c2 skin": hexs(0x27), "c3 hair/brown": hexs(0x18)
                }
            },
            "spr_cursor": {
                "file": "assets/spr_cursor.png",
                "import_as": "Sprite (Load Sprite, 1 frame)",
                "size_px": [8, 8],
                "subimages": 1,
                "origin": "Top Left (0, 0)",
                "transparent_pixels": True,
                "palette": "BG palette 1: c1 = 0x36 peach (255,190,178), c2 = 0x17 brown (203,77,12), c3 = 0x0F black (0,0,0)"
            },
            "spr_coin": {
                "file": "assets/spr_coin.png",
                "import_as": "Sprite named spr_coin: in the GMS 1.4 Sprite Editor use File > Create from Strip on this PNG, with 8x8 image size and 4 images.",
                "strip_size_px": [32, 8],
                "subimage_size_px": [8, 8],
                "subimages": 4,
                "origin": "Top Left (0, 0)",
                "subimage_table": {
                    "0": "Title shimmer 0x27 (255,154,56) for 24 frames (includes authentic NES rim pixels)",
                    "1": "Title shimmer 0x17 (203,77,12) for 8 frames (used twice per cycle)",
                    "2": "Title shimmer 0x07 (125,8,0) for 8 frames",
                    "3": "Intro-card static coin (0x27 body + authentic card 0x1C rim pixels, transparent over black) drawn on sk=9..144"
                }
            },
            "spr_smb_font": {
                "file": "assets/spr_smb_font.png",
                "import_as": "Sprite named spr_smb_font: in the GMS 1.4 Sprite Editor use File > Create from Strip on this PNG, with 8x8 image size and 64 images.",
                "strip_size_px": [512, 8],
                "subimage_size_px": [8, 8],
                "subimages": 64,
                "origin": "Top Left (0, 0)",
                "subimage_order": "0..9='0'..'9', 10..35='A'..'Z', 36..61='a'..'z', 62='-', 63=multiplication cross (NES tile 0x29)",
                "global_smb_charset": tr.SMB_CHARSET_GML,
                "charset_length": len(tr.SMB_CHARSET_GML),
                "cell_model": "Uncropped 8x8 cells, white (255,255,255) on transparent, so draw_sprite(spr_smb_font, sub, x, y) places glyphs exactly like BG font tiles at 8px grid positions.",
                "multiply_sign_note": "No non-ASCII '×' literal is used in .gml scripts (GMS 1.4 string/encoding pitfall). Use draw_sprite(spr_smb_font, 63, x, y) for the multiplication cross."
            },
            "spr_title_edition": {
                "file": "assets/spr_title_edition.png",
                "import_as": "Sprite (Load Sprite, 1 frame)",
                "size_px": list(tag_im.size),
                "subimages": 1,
                "origin": "Top Left (0, 0)",
                "draw_at": [tag_draw_x, tag_draw_y],
                "face_rgb": list(peach_rgb),
                "shadow_rgb": [0, 0, 0],
                "layout": f"layout_text('{EDITION_TEXT}', gap=1, space_advance=5), w={w_txt}px, centered at cx={EDITION_CX}, baseline y_top+6 = {EDITION_Y_TOP + 6}"
            },
            "spr_title_credit": {
                "file": "assets/spr_title_credit.png",
                "import_as": "Sprite (Load Sprite, 1 frame)",
                "size_px": list(cred_im.size),
                "subimages": 1,
                "origin": "Top Left (0, 0)",
                "draw_at": [cred_x, cred_y],
                "color_rgb": [255, 255, 255],
                "layout": f"'{tr.CREDIT_TEXT}' centered (x=13..242) below signboard, ink y=123..130 (descenders at 130), menu starts at y=144"
            }
        },
        "colors_master_palette": nes_rgb_table,
        "keys_default": {
            "START": "vk_enter (Enter)",
            "SELECT": "vk_shift (Left/Right Shift; change SELECT_KEY in obj_title Create to remap)"
        },
        "coin_shimmer_cycle": {
            "period_frames": 48,
            "period_seconds_at_60fps": round(48 / 60.0, 4),
            "table": [
                {"frames_coin_t": "0..23 (24f)", "coin_sub": 0, "palram13": "0x27", "rgb": list(pm[0x27])},
                {"frames_coin_t": "24..31 (8f)", "coin_sub": 1, "palram13": "0x17", "rgb": list(pm[0x17])},
                {"frames_coin_t": "32..39 (8f)", "coin_sub": 2, "palram13": "0x07", "rgb": list(pm[0x07])},
                {"frames_coin_t": "40..47 (8f)", "coin_sub": 1, "palram13": "0x17", "rgb": list(pm[0x17])}
            ]
        },
        "start_sequence_after_start_press": {
            "press_frame_draw_sk": "sk=0 is drawn on the exact frame START is pressed (phase switches to 1, sk=0; sk increments on later Steps).",
            "timings": [
                {"sk": "0", "nes_equiv_k": "k=1 (1f)", "draw": "Full title screen (bg, coin, Mario, cursor, edition, credit), input ignored"},
                {"sk": "1..2", "nes_equiv_k": "k=2..3 (2f)", "draw": "Title screen with Mario hidden (NES hides Mario sprite here; cursor, coin and tag stay)"},
                {"sk": "3", "nes_equiv_k": "k=4 (1f)", "draw": "Solid NES sky-blue rectangle (93,150,255) (NES PPUMASK=0x06, backdrop 0x22)"},
                {"sk": "4..8", "nes_equiv_k": "k=5..9 (5f)", "draw": "Solid black rectangle (0,0,0)"},
                {"sk": "9..144", "nes_equiv_k": "k=10..145 (136f = 2.27s)", "draw": "WORLD 1-1 lives card on black (HUD via font strip, static coin sub 3, center WORLD 1-1, Mario at (96,105), x at (120,112), 3 at (144,112))"},
                {"room_goto_trigger": "Step when sk reaches 145 (145 frames total after press, ~2.42s at room_speed=60)", "action": "room_goto(target_room) where target_room = rm_world1_1"}
            ]
        },
        "audio_note": "Verified with FCEUX PCM capture: real NES title idle, SELECT press and the title->intro-card transition produce 0 audio samples (silent). Overworld BGM only starts when gameplay begins inside World 1-1 (so rm_world1_1 handles level music).",
        "verification_tool": "tools/verify_title_assets.py (loads exported PNGs from disk and checks against fresh FCEUX screenshots)."
    }

    mpath = REPO / "title_screen" / "manifest.json"
    mpath.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("Wrote", mpath)
    print("Assets written:", sorted(p.name for p in OUT_DIR.glob("*.png")))


if __name__ == "__main__":
    main()
