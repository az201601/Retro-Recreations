#!/usr/bin/env python3
"""
extract_assets.py — Reproducible NES Gradius (USA) asset & data extractor for GMS 1.4.1760.

Outputs (relative to repo root):
  assets/palette/     fceux_default.pal (192 B), palette_metadata.json
  assets/sprites/     RGBA PNG horizontal strips + sprites_manifest.json
  assets/tilesets/    Stage 1 & HUD 8x8 tilesets
  assets/maps/        Stitched Stage 1 playfield, 2048px-safe GMS 1.4 chunks,
                      transparent green-trees foreground overlay, collision
                      overlay, and stage1_map_data.json
  assets/audio/       Isolated 44.1 kHz 16-bit mono WAVs + audio_manifest.json
  gml/scripts/        Generated ROM-exact scr_stage1_collision_data.gml and
                      scr_stage1_spawns.gml

Working defaults:
  - Palette: FCEUX 2.8.1 built-in default 64-color master palette (PLTE[128..191])
  - Viewport: native 256x240 NTSC PPU frame (playfield y=0..208, HUD y=209..239)
  - Audio: 44100 Hz, 16-bit signed PCM mono, FCEUX --soundq 2

Usage:
  python3 tools/extract_assets.py [--audio-only] [--skip-audio] [--skip-map] [--work-dir /tmp/g_re/build]
"""

import argparse
import array
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import wave
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parent.parent
ROM_PATH = REPO / "Gradius (USA).nes"
FCEUX_BIN = REPO / "tools" / "emu" / "fceux"

# NTSC NES exact frame rate & samples per frame at 44.1 kHz
NTSC_FPS = 1789772.7272727273 / 29780.5  # 60.0988138974405 Hz
SAMPLE_RATE = 44100
SPF = SAMPLE_RATE / NTSC_FPS             # 733.791519... samples/frame

# CNROM bus-conflict bank table at PRG $8AA8: logical $2D -> physical CHR 8K bank
CNROM_BANK_MAP = [0, 2, 1, 3]

# Stage 1 NES palette RAM ($3F00-$3F1F)
STAGE1_BG_PALS = [
    [0x0F, 0x12, 0x30, 0x0F],  # pal 0: blue stars / HUD normal
    [0x0F, 0x27, 0x30, 0x0F],  # pal 1: orange stars / HUD highlighted
    [0x0F, 0x19, 0x2A, 0x30],  # pal 2: green trees (non-solid foreground)
    [0x0F, 0x07, 0x17, 0x26],  # pal 3: brown/red-orange Stage 1 rock & volcanoes
]
STAGE1_SPR_PALS = [
    [0x0F, 0x0C, 0x26, 0x30],  # pal 0: dark teal, orange-red, white (Vic Viper)
    [0x0F, 0x0C, 0x2C, 0x30],  # pal 1: dark teal, bright cyan, white (shield, laser, hatch)
    [0x0F, 0x21, 0x26, 0x30],  # pal 2: light blue, orange-red, white (standard enemies)
    [0x0F, 0x06, 0x26, 0x30],  # pal 3: dark red, orange-red, white (red capsule enemies, options, fx)
]

# Audio table: (filename_stem, hex_id, kind, loop_hint, notes)
AUDIO_SPECS = [
    ("bgm_game_start",     0x90, "bgm_oneshot", False, "Game start jingle (3ch: $10-$12, PRG $813B)"),
    ("bgm_stage_intro",    0x93, "bgm_loop",    True,  "Challenger 1985 — intro screens $00-$03 & post-boss $0D1F-$0DFF (3ch: $13-$15)"),
    ("bgm_stage1",         0x96, "bgm_loop",    True,  "Beginning of the History — Stage 1 screens $04-$0B (3ch: $16-$18)"),
    ("bgm_boss",           0xA5, "bgm_loop",    True,  "Aircraft Carrier — volcano $0C & Big Core $0D (3ch: $25-$27; 78f intro + 384f loop = 462f at PRG $FD6B-$FDE7)"),
    ("bgm_game_over",      0xAF, "bgm_oneshot", False, "Game Over jingle (3ch: $2F-$31, PRG $981E)"),
    ("sfx_shot",           0x01, "sfx",         False, "Normal / Double shot fire (PRG $A0E6)"),
    ("sfx_laser",          0x02, "sfx",         False, "Laser beam fire (PRG $A0E7)"),
    ("sfx_metal_hit",      0x05, "sfx",         False, "Shot hits armored hull / invulnerable Big Core (PRG $C06B)"),
    ("sfx_enemy_explode",  0x06, "sfx",         False, "Standard enemy explosion (Fan/Garun/Rugal/Jumper/Rush, PRG $BE6E)"),
    ("sfx_ducker_explode", 0x08, "sfx",         False, "Ducker, Turret (Dee-01), & Big Core barrier explosion (PRG $BE6E / $B94A)"),
    ("sfx_rock_explode",   0x09, "sfx",         False, "Volcano rock explosion (PRG $BE6E / $BFB4)"),
    ("sfx_hatch_explode",  0x0A, "sfx",         False, "Hatch destroyed explosion (PRG $AF80)"),
    ("sfx_capsule_blue",   0x0B, "sfx",         False, "Blue capsule screen-clear pickup (PRG $C18F)"),
    ("sfx_capsule_red",    0x0D, "sfx",         False, "Red power-up capsule pickup (PRG $896C)"),
    ("sfx_powerup",        0x0E, "sfx",         False, "Power-up activation (PRG $89A7 / $89DD)"),
    ("sfx_volcano_rumble", 0x0F, "sfx_loop",    True,  "Twin volcano eruption rumble, stopped via $3F (PRG $C48A / $9A06)"),
    ("sfx_bonus_1up",      0x36, "sfx",         False, "1UP / hidden 5000 bonus jingle (PRG $84F2 / $C166)"),
    ("sfx_pause",          0x3B, "sfx",         False, "Pause toggle chime (PRG $9AFA)"),
    ("sfx_boss_explode",   0xAC, "sfx",         False, "Big Core boss destroyed (3ch: $2C-$2E, PRG $B983)"),
    ("sfx_player_death",   0xF7, "sfx",         False, "Vic Viper destroyed (4ch: $37-$3A, PRG $C1F5)"),
]


def run_cmd(cmd):
    res = subprocess.run(cmd, cwd=str(REPO), stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if res.returncode != 0:
        raise RuntimeError(f"Command failed ({res.returncode}): {' '.join(cmd)}\nSTDOUT:\n{res.stdout}\nSTDERR:\n{res.stderr}")
    return res.stdout


def extract_master_palette(ref_png: Path, out_pal_dir: Path):
    """Extract FCEUX 2.8.1 built-in default 64-color palette from PNG PLTE[128..191]."""
    im = Image.open(ref_png)
    assert im.mode == "P", f"Expected indexed PNG from FCEUX, got {im.mode}"
    plte = im.getpalette()
    assert plte and len(plte) >= 192 * 3, "PNG PLTE too short"
    master = [(plte[(128 + i) * 3], plte[(128 + i) * 3 + 1], plte[(128 + i) * 3 + 2]) for i in range(64)]

    out_pal_dir.mkdir(parents=True, exist_ok=True)
    pal_bytes = bytes(c for rgb in master for c in rgb)
    (out_pal_dir / "fceux_default.pal").write_bytes(pal_bytes)

    def fmt_sub(pals):
        return [
            [{"nes": f"${idx:02X}", "rgb": list(master[idx]), "hex": f"#{master[idx][0]:02X}{master[idx][1]:02X}{master[idx][2]:02X}"}
             for idx in p]
            for p in pals
        ]

    meta = {
        "source": "FCEUX 2.8.1 built-in default palette (PNG PLTE[128..191])",
        "master_64": [
            {"nes": f"${i:02X}", "rgb": list(master[i]), "hex": f"#{master[i][0]:02X}{master[i][1]:02X}{master[i][2]:02X}"}
            for i in range(64)
        ],
        "stage1_bg": fmt_sub(STAGE1_BG_PALS),
        "stage1_bg_boss_blackout": fmt_sub([
            STAGE1_BG_PALS[0], STAGE1_BG_PALS[1],
            [0x0F, 0x0F, 0x0F, 0x0F], [0x0F, 0x0F, 0x0F, 0x0F],
        ]),
        "stage1_spr": fmt_sub(STAGE1_SPR_PALS),
        "hud_bg_normal_index": 0,
        "hud_bg_highlight_index": 1,
    }
    (out_pal_dir / "palette_metadata.json").write_text(json.dumps(meta, indent=2) + "\n")
    return master


def read_metasprite(prg: bytes, ms_id: int):
    """Return list of (dy, tile, attr, dx) tuples from PRG $8D9E table."""
    ptr = struct.unpack_from("<H", prg, 0x8D9E - 0x8000 + ms_id * 2)[0]
    cnt = prg[ptr - 0x8000]
    return [struct.unpack_from("bBBb", prg, ptr - 0x8000 + 1 + i * 4) for i in range(cnt)]


def render_metasprite_pixels(chr_rom: bytes, master, items, bank=0, attr_or=0):
    """Return dict {(x, y): (r, g, b, 255)} for all opaque pixels of a metasprite."""
    pix = {}
    # Draw in reverse OAM order so earlier OAM entries win on overlap (NES hardware priority)
    for dy, tile, attr, dx in reversed(items):
        a = attr | attr_or
        pt = tile & 1
        tbase = tile & 0xFE
        hflip = (a >> 6) & 1
        vflip = (a >> 7) & 1
        pal = STAGE1_SPR_PALS[a & 3]
        for half in range(2):
            th = tbase + (half ^ vflip)
            off = bank * 8192 + pt * 4096 + th * 16
            for py in range(8):
                sy = (7 - py) if vflip else py
                b0 = chr_rom[off + sy]
                b1 = chr_rom[off + sy + 8]
                for px in range(8):
                    sx = px if hflip else (7 - px)
                    v = ((b0 >> sx) & 1) | (((b1 >> sx) & 1) << 1)
                    if v:
                        r, g, b = master[pal[v]]
                        pix[(dx + px, dy + half * 8 + py)] = (r, g, b, 255)
    return pix


def render_bg_tile_rgba(chr_rom: bytes, master, bank: int, tile: int, pal, transparent_zero=False):
    im = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    off = bank * 8192 + tile * 16
    for py in range(8):
        b0 = chr_rom[off + py]
        b1 = chr_rom[off + py + 8]
        for px in range(8):
            v = ((b0 >> (7 - px)) & 1) | (((b1 >> (7 - px)) & 1) << 1)
            if v == 0 and transparent_zero:
                continue
            r, g, b = master[pal[v]]
            im.putpixel((px, py), (r, g, b, 255))
    return im


def save_strip(out_path: Path, frame_pix_list):
    """Pack a list of pixel dicts into a tight-union horizontal RGBA PNG strip.
    Returns (frame_w, frame_h, xorig, yorig, tight_bbox)."""
    all_pts = [pt for fp in frame_pix_list for pt in fp.keys()]
    min_x = min(p[0] for p in all_pts)
    max_x = max(p[0] for p in all_pts)
    min_y = min(p[1] for p in all_pts)
    max_y = max(p[1] for p in all_pts)
    fw = max_x - min_x + 1
    fh = max_y - min_y + 1
    n = len(frame_pix_list)
    strip = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i, fp in enumerate(frame_pix_list):
        ox = i * fw - min_x
        oy = -min_y
        for (px, py), rgba in fp.items():
            strip.putpixel((ox + px, oy + py), rgba)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    strip.save(out_path)
    # xorig/yorig align the sprite origin with NES entity RAM ($0360, $0320).
    # Draw at (round(x), round(y) + 1) to match NES hardware OAM Y+1 scanline offset.
    return fw, fh, -min_x, -min_y, [min_x, min_y, max_x, max_y]


def extract_sprites(prg: bytes, chr_rom: bytes, master, out_dir: Path):
    """Extract all Stage 1 & Core sprite strips + HUD sprites + manifest."""
    # Each entry: (rel_path, gms_name, frames_spec, bank, notes, behind_bg)
    # frames_spec: list of (ms_id, attr_or)
    def seq(ids, aor=0):
        return [(m, aor) for m in ids]

    specs = [
        # Player & weapons
        ("player/spr_vic_viper_strip3.png",       "spr_vic_viper",       seq([0x01, 0x02, 0x03]), 0, "Vic Viper: 0=neutral, 1=down, 2=up (8f bank timer)", True),
        ("player/spr_option_strip2.png",          "spr_option",          seq([0x04, 0x05]),       0, "Option orb: alternates every 8f", False),
        ("player/spr_shield_blue_strip4.png",     "spr_shield_blue",     seq([0x5A, 0x5B, 0x5C, 0x5D], 0), 0, "Shield HP 2..5 (4f/frame)", True),
        ("player/spr_shield_red_strip4.png",      "spr_shield_red",      seq([0x5A, 0x5B, 0x5C, 0x5D], 3), 0, "Shield HP 1 warning (4f/frame)", True),
        ("player/spr_player_death_strip4.png",    "spr_player_death",    seq([0x2D, 0x2E, 0x2F, 0x30]), 0, "Vic Viper death ($C0FA: 0,1,2,3,3 at 10f/step)", False),
        ("player/spr_shot.png",                   "spr_shot",            seq([0x06]), 0, "Normal / Double straight shot", True),
        ("player/spr_double.png",                 "spr_double",          seq([0x24]), 0, "Double diagonal-up shot", True),
        ("player/spr_laser.png",                  "spr_laser",           seq([0x07]), 0, "Laser beam (16px sprite, 48px ROM hitbox width)", True),
        ("player/spr_missile_fall.png",           "spr_missile_fall",    seq([0x0A]), 0, "Falling missile (vx=0.5, vy=2)", True),
        ("player/spr_missile_ground.png",         "spr_missile_ground",  seq([0x08]), 0, "Ground-crawling missile (vx=2, vy=0)", True),

        # Pickups & popups
        ("pickups/spr_capsule_red_strip3.png",    "spr_capsule_red",     seq([0x10, 0x11, 0x12]), 0, "Red power-up capsule (7f/frame)", False),
        ("pickups/spr_capsule_blue_strip3.png",   "spr_capsule_blue",    seq([0x13, 0x14, 0x15]), 0, "Blue screen-clear capsule (1 in 16, 7f/frame)", False),
        ("pickups/spr_popup_5000.png",            "spr_popup_5000",      seq([0xA1]), 0, "Hidden 5000 bonus popup", False),
        ("pickups/spr_popup_1up.png",             "spr_popup_1up",       seq([0xA3]), 0, "Hidden 1UP bonus popup", False),

        # Enemies (blue + red capsule-dropper variants)
        ("enemies/spr_fan_blue_strip4.png",       "spr_fan_blue",        seq([0x0C, 0x0D, 0x0E, 0x0F], 0), 0, "Fan ($05) blue (7f/frame)", False),
        ("enemies/spr_fan_red_strip4.png",        "spr_fan_red",         seq([0x0C, 0x0D, 0x0E, 0x0F], 3), 0, "Fan ($05) red (unused in Stage 1 waves, reserved)", False),
        ("enemies/spr_rugal_blue_strip3.png",     "spr_rugal_blue",      seq([0x38, 0x39, 0x3A], 0), 0, "Rugal ($08) blue: 0=up, 1=down, 2=level", False),
        ("enemies/spr_rugal_red_strip3.png",      "spr_rugal_red",       seq([0x38, 0x39, 0x3A], 3), 0, "Rugal ($08) red", False),
        ("enemies/spr_garun_blue_strip4.png",     "spr_garun_blue",      seq([0x20, 0x21, 0x22, 0x23], 0), 0, "Garun ($04) blue (7f/frame)", False),
        ("enemies/spr_garun_red_strip4.png",      "spr_garun_red",       seq([0x20, 0x21, 0x22, 0x23], 3), 0, "Garun ($04) red (drops capsule)", False),
        ("enemies/spr_jumper_blue_strip4.png",    "spr_jumper_blue",     seq([0x16, 0x17, 0x18, 0x19], 0), 0, "Jumper/Hopper ($06) blue (7f/frame)", True),
        ("enemies/spr_jumper_red_strip4.png",     "spr_jumper_red",      seq([0x16, 0x17, 0x18, 0x19], 3), 0, "Jumper/Hopper ($06) red (drops capsule)", True),
        # Ducker ($07 floor, $13 ceiling): 0-1 walk left, 2 aim left, 3-4 walk right, 5 aim right
        ("enemies/spr_ducker_floor_blue_strip6.png", "spr_ducker_floor_blue", seq([0x1A, 0x1B, 0x1C, 0x1D, 0x1E, 0x1F], 0x00), 0, "Ducker floor ($07) blue: 0-1 walk L, 2 aim L, 3-4 walk R, 5 aim R", True),
        ("enemies/spr_ducker_floor_red_strip6.png",  "spr_ducker_floor_red",  seq([0x1A, 0x1B, 0x1C, 0x1D, 0x1E, 0x1F], 0x03), 0, "Ducker floor ($07) red", True),
        ("enemies/spr_ducker_ceil_blue_strip6.png",  "spr_ducker_ceil_blue",  seq([0x1A, 0x1B, 0x1C, 0x1D, 0x1E, 0x1F], 0x80), 0, "Ducker ceiling ($13) blue (ROM attr |= $80 V-flip)", True),
        ("enemies/spr_ducker_ceil_red_strip6.png",   "spr_ducker_ceil_red",   seq([0x1A, 0x1B, 0x1C, 0x1D, 0x1E, 0x1F], 0x83), 0, "Ducker ceiling ($13) red (drops capsule)", True),
        # Dee-01 Turret ($11 floor, $12 ceiling): $B086 = [74,73,72,75,76,77]
        ("enemies/spr_turret_floor_blue_strip6.png", "spr_turret_floor_blue", seq([0x74, 0x73, 0x72, 0x75, 0x76, 0x77], 0x00), 0, "Dee-01 floor turret ($11) blue: 0=L-steep,1=L-mid,2=L-low,3=R-steep,4=R-mid,5=R-low", True),
        ("enemies/spr_turret_floor_red_strip6.png",  "spr_turret_floor_red",  seq([0x74, 0x73, 0x72, 0x75, 0x76, 0x77], 0x03), 0, "Dee-01 floor turret ($11) red (drops capsule)", True),
        ("enemies/spr_turret_ceil_blue_strip6.png",  "spr_turret_ceil_blue",  seq([0x74, 0x73, 0x72, 0x75, 0x76, 0x77], 0x80), 0, "Dee-01 ceiling turret ($12) blue (ROM attr |= $80)", True),
        ("enemies/spr_turret_ceil_red_strip6.png",   "spr_turret_ceil_red",   seq([0x74, 0x73, 0x72, 0x75, 0x76, 0x77], 0x83), 0, "Dee-01 ceiling turret ($12) red", True),
        # Hatches ($0F floor, $10 ceiling)
        ("enemies/spr_hatch_floor_blue.png",      "spr_hatch_floor_blue", seq([0x78], 0x00), 0, "Floor Hatch ($0F) healthy (0..2 damage)", True),
        ("enemies/spr_hatch_floor_red.png",       "spr_hatch_floor_red",  seq([0x78], 0x03), 0, "Floor Hatch ($0F) damaged (3..4 damage, 5 HP total)", True),
        ("enemies/spr_hatch_ceil_blue.png",       "spr_hatch_ceil_blue",  seq([0x79], 0x00), 0, "Ceiling Hatch ($10) healthy", True),
        ("enemies/spr_hatch_ceil_red.png",        "spr_hatch_ceil_red",   seq([0x79], 0x03), 0, "Ceiling Hatch ($10) damaged (3..4 damage, 5 HP total)", True),
        # Hatch-spawned Rush ($09 floor / $0C ceiling): $B33B with V-flip on indices 4..7, 4f/frame
        ("enemies/spr_rush_strip8.png",           "spr_rush",
         [(0x5E, 0), (0x5F, 0), (0x60, 0), (0x61, 0), (0x62, 0x80), (0x61, 0x80), (0x60, 0x80), (0x5F, 0x80)],
         0, "Hatch-spawned Rush ($09/$0C) 8-frame tumble (4f/frame)", True),
        ("enemies/spr_volcano_rock.png",          "spr_volcano_rock",    seq([0x58]), 0, "Volcano rock ($0A)", False),
        ("enemies/spr_enemy_bullet.png",          "spr_enemy_bullet",    seq([0x25]), 0, "Aimed enemy bullet", False),

        # Big Core boss (CHR bank 2!)
        ("boss/spr_big_core_hull.png",            "spr_big_core_hull",     seq([0x85]), 2, "Big Core outer hull (drawn at boss_x, boss_y - 20)", False),
        ("boss/spr_big_core_core_strip2.png",     "spr_big_core_core",     [(0x32, 0), (0x32, 3)], 2, "Big Core core: 0=cyan (vulnerable), 1=red (invulnerable/warning)", False),
        ("boss/spr_big_core_barriers_strip6.png", "spr_big_core_barriers", seq([0x6C, 0x6D, 0x6E, 0x6F, 0x70, 0x71]), 2, "Big Core barrier states for damage 0..5 (destroyed at 6)", False),
        ("boss/spr_big_core_laser.png",           "spr_big_core_laser",    seq([0x41]), 2, "Big Core horizontal laser", False),

        # Explosions (6f/frame via $AE99)
        ("fx/spr_exp_fan_strip3.png",             "spr_exp_fan",         seq([0x26, 0x27, 0x28]), 0, "Fan explosion (type 0, 6f/frame)", False),
        ("fx/spr_exp_enemy_strip4.png",           "spr_exp_enemy",       seq([0x29, 0x2A, 0x2B, 0x2C]), 0, "Standard enemy explosion (type 1, 6f/frame)", False),
        ("fx/spr_exp_large_strip5.png",           "spr_exp_large",       seq([0x6B, 0x6A, 0x69, 0x68, 0x6A]), 0, "Hatch explosion (type 2, 6f/frame)", False),
        ("fx/spr_exp_boss_strip6.png",            "spr_exp_boss",        seq([0xA2, 0x6B, 0x6A, 0x69, 0x68, 0x6A]), 2, "Big Core explosion (type 4, 6f/frame)", False),
    ]

    manifest = {
        "coordinate_note": (
            "Each sprite's (xorig, yorig) matches the exact NES entity origin ($0360, $0320). "
            "Draw at (floor(x), floor(y) + 1) to reproduce the NES PPU hardware OAM Y+1 scanline delay. "
            "All collision in the accompanying GML code uses the exact ROM byte-box formulas, not GMS sprite masks."
        ),
        "sprites": [],
    }

    for rel, name, frames_spec, bank, notes, behind_bg in specs:
        fp_list = [render_metasprite_pixels(chr_rom, master, read_metasprite(prg, m), bank=bank, attr_or=aor)
                   for (m, aor) in frames_spec]
        fw, fh, xorig, yorig, bbox = save_strip(out_dir / rel, fp_list)
        manifest["sprites"].append({
            "gms_name": name,
            "file": f"assets/sprites/{rel}",
            "frames": len(frames_spec),
            "frame_width": fw,
            "frame_height": fh,
            "strip_width": fw * len(frames_spec),
            "strip_height": fh,
            "xorig": xorig,
            "yorig": yorig,
            "nes_bbox_rel": bbox,
            "chr_bank": bank,
            "behind_bg_trees": behind_bg,
            "rom_metasprites": [{"id": f"${m:02X}", "attr_or": f"${aor:02X}"} for m, aor in frames_spec],
            "notes": notes,
        })

    # --- HUD sprites from CHR Bank 1 PT0 ---
    hud_dir = out_dir / "hud"
    hud_dir.mkdir(parents=True, exist_ok=True)

    def build_tile_row(tile_ids, pal, transparent_zero=False):
        im = Image.new("RGBA", (len(tile_ids) * 8, 8), (0, 0, 0, 0))
        for i, tid in enumerate(tile_ids):
            im.paste(render_bg_tile_rgba(chr_rom, master, 1, tid, pal, transparent_zero), (i * 8, 0))
        return im

    def add_hud_entry(rel, name, im, frames, notes):
        im.save(out_dir / rel)
        manifest["sprites"].append({
            "gms_name": name,
            "file": f"assets/sprites/{rel}",
            "frames": frames,
            "frame_width": im.width // frames,
            "frame_height": im.height,
            "strip_width": im.width,
            "strip_height": im.height,
            "xorig": 0,
            "yorig": 0,
            "chr_bank": 1,
            "behind_bg_trees": False,
            "notes": notes,
        })

    # Power-up gauge 7 boxes: SPEED UP, MISSILE, DOUBLE, LASER, OPTION, ?, BLANK (PRG $8732-$876F)
    gauge_tiles = [
        [0x09, 0x0A, 0x0B, 0x0C],  # SPEED UP
        [0x0D, 0x0E, 0x0F, 0x10],  # MISSILE
        [0x11, 0x12, 0x13, 0x14],  # DOUBLE
        [0x15, 0x16, 0x17, 0x18],  # LASER
        [0x19, 0x1A, 0x1B, 0x1C],  # OPTION
        [0x1D, 0x62, 0x63, 0x1F],  # ?
        [0x1D, 0x1E, 0x1E, 0x1F],  # BLANK (owned / maxed)
    ]
    for pname, pi in [("blue", 0), ("orange", 1)]:
        strip = Image.new("RGBA", (32 * 7, 8), (0, 0, 0, 0))
        for idx, tids in enumerate(gauge_tiles):
            strip.paste(build_tile_row(tids, STAGE1_BG_PALS[pi], transparent_zero=False), (idx * 32, 0))
        add_hud_entry(f"hud/spr_hud_gauge_{pname}_strip7.png", f"spr_hud_gauge_{pname}", strip, 7,
                      f"Power-up gauge boxes ({pname}): 0=SPEED UP,1=MISSILE,2=DOUBLE,3=LASER,4=OPTION,5=?,6=BLANK")

    # Life icon ($61)
    add_hud_entry("hud/spr_hud_life_icon.png", "spr_hud_life_icon",
                  build_tile_row([0x61], STAGE1_BG_PALS[0], transparent_zero=True), 1,
                  "HUD life indicator icon (CHR bank 1 tile $61)")

    # Digits 0..9 ($30..$39)
    add_hud_entry("hud/spr_hud_digits_strip10.png", "spr_hud_digits",
                  build_tile_row(list(range(0x30, 0x3A)), STAGE1_BG_PALS[0], transparent_zero=True), 10,
                  "HUD digits 0-9 (8x8, CHR bank 1 tiles $30-$39)")

    # Labels: 1P, HI, GAME OVER
    add_hud_entry("hud/spr_hud_1p.png", "spr_hud_1p",
                  build_tile_row([0x31, 0x66], STAGE1_BG_PALS[0], transparent_zero=True), 1,
                  "HUD '1P' label (tiles $31 $66)")
    add_hud_entry("hud/spr_hud_hi.png", "spr_hud_hi",
                  build_tile_row([0x64, 0x65], STAGE1_BG_PALS[0], transparent_zero=True), 1,
                  "HUD 'HI' label (tiles $64 $65)")
    # PRG $86E8: 31 66 00 00 01 02 03 04 00 05 06 04 07 = "1P  GAME OVER"
    add_hud_entry("hud/spr_hud_gameover.png", "spr_hud_gameover",
                  build_tile_row([0x31, 0x66, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04, 0x00, 0x05, 0x06, 0x04, 0x07],
                                 STAGE1_BG_PALS[0], transparent_zero=True), 1,
                  "HUD '1P  GAME OVER' banner (PRG $86E8, replaces power-up bar at x=72, y=212)")

    (out_dir / "sprites_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    return manifest


def extract_tilesets(chr_rom: bytes, master, out_dir: Path, used_pairs):
    out_dir.mkdir(parents=True, exist_ok=True)
    for pi in range(4):
        im = Image.new("RGBA", (128, 128), (0, 0, 0, 255))
        for t in range(256):
            r, c = divmod(t, 16)
            im.paste(render_bg_tile_rgba(chr_rom, master, 0, t, STAGE1_BG_PALS[pi]), (c * 8, r * 8))
        im.save(out_dir / f"bg_stage1_tileset_pal{pi}.png")

    for pi in range(2):
        im = Image.new("RGBA", (128, 128), (0, 0, 0, 255))
        for t in range(256):
            r, c = divmod(t, 16)
            im.paste(render_bg_tile_rgba(chr_rom, master, 1, t, STAGE1_BG_PALS[pi]), (c * 8, r * 8))
        im.save(out_dir / f"bg_hud_tileset_pal{pi}.png")

    # Compact combined tileset of unique (bank, tile, pal_idx, boss_black) used in Stage 1
    ordered = sorted(used_pairs)
    cols = 16
    rows = max(1, (len(ordered) + cols - 1) // cols)
    comb = Image.new("RGBA", (cols * 8, rows * 8), (0, 0, 0, 255))
    index_map = []
    for idx, (bank, t, pi, bb) in enumerate(ordered):
        pal = [0x0F, 0x0F, 0x0F, 0x0F] if (bb and pi >= 2) else STAGE1_BG_PALS[pi]
        r, c = divmod(idx, cols)
        comb.paste(render_bg_tile_rgba(chr_rom, master, bank, t, pal), (c * 8, r * 8))
        index_map.append({"index": idx, "chr_bank": bank, "tile": f"${t:02X}", "pal": pi, "boss_black": bool(bb)})
    comb.save(out_dir / "bg_stage1_tileset_combined.png")
    (out_dir / "stage1_tileset_index.json").write_text(json.dumps(index_map, indent=2) + "\n")


def extract_stage1_map(chr_rom: bytes, master, dump_path: Path, out_dir: Path):
    raw = dump_path.read_bytes()
    n_cols = 480
    rec_sz = 48
    assert len(raw) == n_cols * rec_sz, f"Unexpected stage1_cols.bin size {len(raw)}"

    # Decode raw nametable (480 x 30 tiles) and collision bitmap (480 x 8 bytes = 480 x 32 2-bit cells)
    nt_tiles = [[0] * n_cols for _ in range(30)]
    nt_pals = [[0] * n_cols for _ in range(30)]
    nt_bank = [0] * n_cols
    nt_bb = [0] * n_cols
    col_raw_bytes = []  # list of 480 bytes-objects (len 8 each)
    used_pairs = set()

    for col in range(n_cols):
        rec = raw[col * rec_sz:(col + 1) * rec_sz]
        s2d = rec[0]
        bb = rec[1]
        tiles = rec[2:32]
        attrs = rec[32:40]
        cbytes = rec[40:48]
        pbank = CNROM_BANK_MAP[s2d & 3]
        nt_bank[col] = pbank
        nt_bb[col] = bb
        col_raw_bytes.append(bytes(cbytes))
        cx = col % 32
        for cy in range(30):
            t = tiles[cy]
            ab = attrs[cy // 4]
            shift = ((cy % 4) // 2) * 4 + ((cx % 4) // 2) * 2
            pi = (ab >> shift) & 3
            nt_tiles[cy][col] = t
            nt_pals[cy][col] = pi
            if cy <= 27:
                used_pairs.add((pbank, t, pi, bb))

    # Render full 3840x240 raw nametable, then shift vertically by scroll Y = 12 ($0C)
    # and crop to screen scanlines y = 0..208 (height = 209 px; sprite-0 HUD split sits at y = 209).
    full_nt = Image.new("RGB", (n_cols * 8, 240), master[0x0F])
    trees_nt = Image.new("RGBA", (n_cols * 8, 240), (0, 0, 0, 0))
    for col in range(n_cols):
        pbank = nt_bank[col]
        bb = nt_bb[col]
        for cy in range(28):  # rows 28..29 are HUD nametable rows
            t = nt_tiles[cy][col]
            pi = nt_pals[cy][col]
            pal = [0x0F, 0x0F, 0x0F, 0x0F] if (bb and pi >= 2) else STAGE1_BG_PALS[pi]
            off = pbank * 8192 + t * 16
            x0, y0 = col * 8, cy * 8
            is_tree = (pi == 2 and not bb and t != 0)
            for py in range(8):
                b0 = chr_rom[off + py]
                b1 = chr_rom[off + py + 8]
                if b0 == 0 and b1 == 0:
                    continue
                for px in range(8):
                    v = ((b0 >> (7 - px)) & 1) | (((b1 >> (7 - px)) & 1) << 1)
                    if v:
                        rgb = master[pal[v]]
                        full_nt.putpixel((x0 + px, y0 + py), rgb)
                        if is_tree:
                            trees_nt.putpixel((x0 + px, y0 + py), (rgb[0], rgb[1], rgb[2], 255))

    # Apply NES fine/coarse vertical scroll Y = 12: screen y shows nametable (y + 12) % 240
    # Height 209 covers scanlines 0..208 (inclusive).
    PLAY_H = 209
    playfield = full_nt.crop((0, 12, n_cols * 8, 12 + PLAY_H))
    trees_pf = trees_nt.crop((0, 12, n_cols * 8, 12 + PLAY_H))

    # Build debug collision overlay (matching exact ROM $C3D3 address mapping)
    overlay = playfield.copy()
    for col in range(n_cols):
        cb = col_raw_bytes[col]
        for cy in range(28):
            val = (cb[cy // 4] >> ((cy % 4) * 2)) & 3
            if val == 0:
                continue
            color = (255, 0, 255) if val == 2 else (0, 255, 0)
            sy0 = cy * 8 - 12
            x0 = col * 8
            for k in range(8):
                for (px, py) in [(x0 + k, sy0), (x0 + k, sy0 + 7), (x0, sy0 + k), (x0 + 7, sy0 + k)]:
                    if 0 <= py < PLAY_H:
                        overlay.putpixel((px, py), color)

    out_dir.mkdir(parents=True, exist_ok=True)
    playfield.save(out_dir / "stage1_playfield.png")
    overlay.save(out_dir / "stage1_collision_overlay.png")
    trees_pf.save(out_dir / "stage1_trees_overlay.png")

    # GMS 1.4 2048px-safe texture-page chunks (2048x209 + 1792x209)
    chunks_dir = out_dir / "stage1_playfield_chunks"
    chunks_dir.mkdir(parents=True, exist_ok=True)
    playfield.crop((0, 0, 2048, PLAY_H)).save(chunks_dir / "bg_stage1_part0.png")
    playfield.crop((2048, 0, 3840, PLAY_H)).save(chunks_dir / "bg_stage1_part1.png")
    trees_pf.crop((0, 0, 2048, PLAY_H)).save(chunks_dir / "bg_stage1_trees_part0.png")
    trees_pf.crop((2048, 0, 3840, PLAY_H)).save(chunks_dir / "bg_stage1_trees_part1.png")

    # Verify where solid terrain exists & zero any accidental boss-area residual collision beyond col 416 ($0D00)
    col_hex = [b.hex().upper() for b in col_raw_bytes]
    # Also note: col 416..479 is boss/post-boss starfield (after $994A clears $0500-$06FF)
    for c in range(416, 480):
        if any(col_raw_bytes[c]):
            # $994A runs at $3E >= $D0 on screen $0D/$0C to clear collision before Big Core
            col_raw_bytes[c] = b"\x00" * 8
            col_hex[c] = "0" * 16

    map_json = {
        "width_px": n_cols * 8,
        "height_px": PLAY_H,
        "viewport_px": [256, 240],
        "hud_split_y": 209,
        "nes_scroll_y_offset": 12,
        "cols": n_cols,
        "rows_nametable": 28,
        "scroll_speed_px_per_frame": 0.5,
        "terrain_start_scroll_x": 0x0400,
        "volcano_stop_scroll_x": 0x0C00,
        "boss_stop_scroll_x": 0x0D00,
        "stage_end_scroll_x": 0x0E00,
        "checkpoints_scroll_x": [0x0000, 0x0200, 0x0400, 0x0600, 0x0800],
        "col_chr_bank": nt_bank,
        "col_boss_blackout": nt_bb,
        "collision_format": (
            "480 columns x 8 bytes (16 uppercase hex chars per column). "
            "Matches NES RAM $0500-$06FF directly. For ROM $C3D3 check at screen (sx, sy): "
            "wx = floor(scroll_x) + sx + 8; col = wx >> 3; row = (sy + 20) >> 3; "
            "val = (byte[row >> 2] >> ((row & 3) * 2)) & 3. 0=empty, 1/3=solid, 2=destructible."
        ),
        "collision_hex": col_hex,
        "tiles_rows_0_27": nt_tiles[:28],
        "pals_rows_0_27": nt_pals[:28],
    }
    (out_dir / "stage1_map_data.json").write_text(json.dumps(map_json) + "\n")
    return used_pairs, col_hex


def decode_stage1_spawns(prg: bytes):
    """Decode Stage 1 chunks 0..5 from PRG $A7D0 exactly matching $A2C0-$A591."""
    def u8(a): return prg[a - 0x8000]
    def u16(a): return struct.unpack_from("<H", prg, a - 0x8000)[0]

    t_single = u16(0xA5FE)
    t_wave = u16(0xA600)
    s1_ptr = u16(0xA7D0)
    spawns = []
    # Only chunks 0..5 run in Stage 1; chunk 6 is suppressed when volcano ends ($99F8 STA $60)
    for ci in range(6):
        sb = ci * 2
        p = u16(s1_ptr + ci * 2)
        while True:
            t = u8(p)
            if t == 0xFF:
                break
            sc_x = sb * 256 + (t << 1)
            code = u8(p + 1)
            assert code < 0xF0, f"Unexpected special spawn ${code:02X} in Stage 1"
            if (code & 0x80) == 0:
                d0, d1, d2 = u8(t_single + code * 3), u8(t_single + code * 3 + 1), u8(t_single + code * 3 + 2)
                # PRG $A3C3-$A3D2
                diff = (d0 - 0xA0) & 0xFF
                if diff < 0x30:
                    sx = 0xF0
                    et = diff
                else:
                    sx = 0x10
                    et = (diff - 0x30) & 0xFF
                spawns.append({
                    "kind": "single",
                    "chunk": ci,
                    "scroll_x": sc_x,
                    "etype": et,
                    "anim_st": 0,
                    "count": 1,
                    "x": sx,
                    "y": d2,
                    "delay": 0,
                    "dy": 0,
                    "flags": d1,
                })
            else:
                wi = (code << 2) & 0xFF
                e0, e1, e2, e3 = [u8(t_wave + wi + k) for k in range(4)]
                pc0, pc1 = u8(0xA592 + e2 * 2), u8(0xA592 + e2 * 2 + 1)
                d0, d1, d2 = u8(0xA5BC + e3 * 3), u8(0xA5BC + e3 * 3 + 1), u8(0xA5BC + e3 * 3 + 2)
                spawns.append({
                    "kind": "wave",
                    "chunk": ci,
                    "scroll_x": sc_x,
                    "etype": e1,
                    "anim_st": e0,
                    "count": pc0 & 0x0F,
                    "x": pc0 & 0xF0,
                    "y": pc1,
                    "delay": d0,
                    "dy": d1 - 256 if d1 >= 128 else d1,
                    "flags": d2,
                })
            p += 2

    # Volcano rock tables ($C4F6: 16 triples of (vx_hi, vy_hi, grav_lo); $C526: 32 bytes = 64 nibbles)
    volc_triples = []
    for i in range(16):
        vx = u8(0xC4F6 + i * 3)
        vy = u8(0xC4F6 + i * 3 + 1)
        gr = u8(0xC4F6 + i * 3 + 2)
        if vx >= 128:
            vx -= 256
        volc_triples.append((vx, vy, gr))
    volc_seq = [u8(0xC526 + i) for i in range(32)]
    return spawns, volc_triples, volc_seq


def write_generated_gml(gml_dir: Path, col_hex, spawns, volc_triples, volc_seq):
    gml_dir.mkdir(parents=True, exist_ok=True)

    # 1. scr_stage1_collision_data.gml
    # Pack 480 * 16 = 7680 hex chars into 16 lines of 30 columns (480 chars/line) for GMS 1.4 compatibility
    lines = [
        "/// scr_stage1_collision_data()",
        "// Auto-generated from Gradius (USA).nes by tools/extract_assets.py.",
        "// Stores exact 480x8-byte NES Stage 1 collision bitmap ($0500-$06FF) in global.s1_col.",
        "// Each 16-char slice corresponds to one 8px-wide column (32 vertical 2-bit cells).",
        "",
        "var s;",
        's = "";',
    ]
    for start in range(0, 480, 20):
        chunk = "".join(col_hex[start:start + 20])
        lines.append(f's += "{chunk}";')
    lines += [
        "",
        "// Pre-decode into 1D byte array global.s1_col[col * 8 + byte_idx] for O(1) lookup",
        'var hex, i, hi, lo;',
        'hex = "0123456789ABCDEF";',
        "for (i = 0; i < 3840; i += 1)",
        "{",
        "    hi = string_pos(string_char_at(s, i * 2 + 1), hex) - 1;",
        "    lo = string_pos(string_char_at(s, i * 2 + 2), hex) - 1;",
        "    global.s1_col[i] = (hi * 16) + lo;",
        "}",
        "global.s1_col_cols = 480;",
        "",
    ]
    (gml_dir / "scr_stage1_collision_data.gml").write_text("\n".join(lines))

    # 2. scr_stage1_spawns.gml
    lines = [
        "/// scr_stage1_spawns()",
        "// Auto-generated from Gradius (USA).nes PRG $A7D0/$A602/$A662/$C4F6/$C526.",
        "// Populates Stage 1 enemy spawn table and twin-volcano rock tables.",
        "",
        f"global.s1_spawn_count = {len(spawns)};",
        "var i;",
        "i = 0;",
    ]
    for sp in spawns:
        kind_i = 0 if sp["kind"] == "single" else 1
        lines.append(
            f"global.sp_sc[i]={sp['scroll_x']}; global.sp_kind[i]={kind_i}; "
            f"global.sp_et[i]={sp['etype']}; global.sp_st[i]={sp['anim_st']}; "
            f"global.sp_cnt[i]={sp['count']}; global.sp_x[i]={sp['x']}; "
            f"global.sp_y[i]={sp['y']}; global.sp_del[i]={sp['delay']}; "
            f"global.sp_dy[i]={sp['dy']}; global.sp_flg[i]={sp['flags']}; i += 1;"
        )
    lines += [
        "",
        "// Volcano rock trajectory table (PRG $C4F6, 16 entries: vx_int, vy_up_int, grav_sub256)",
    ]
    for idx, (vx, vy, gr) in enumerate(volc_triples):
        lines.append(f"global.volc_vx[{idx}] = {vx}; global.volc_vy[{idx}] = {vy}; global.volc_gr[{idx}] = {gr};")
    lines += [
        "",
        "// Volcano 32-byte nibble pattern (PRG $C526, 64 alternating left/right rock spawns)",
    ]
    for idx, b in enumerate(volc_seq):
        lines.append(f"global.volc_seq[{idx}] = {b};")
    lines.append("")
    (gml_dir / "scr_stage1_spawns.gml").write_text("\n".join(lines))


def read_wav_i16(path: Path):
    with wave.open(str(path), "rb") as wf:
        assert wf.getnchannels() == 1 and wf.getsampwidth() == 2 and wf.getframerate() == SAMPLE_RATE
        data = array.array("h")
        data.frombytes(wf.readframes(wf.getnframes()))
        return data


def write_wav_i16(path: Path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(samples.tobytes())


def refine_loop_offset(samples, s_approx, e_approx, win=1024, search=48):
    """Find integer sample shift in [-search, +search] minimizing L1 diff between loop start and end."""
    n = len(samples)
    best_d = 0
    best_err = float("inf")
    # Subsample by 2 for speed while staying exact to 1 sample in shift
    for d in range(-search, search + 1):
        e = e_approx + d
        if s_approx < 0 or e + win >= n:
            continue
        err = 0
        for k in range(0, win, 2):
            diff = samples[s_approx + k] - samples[e + k]
            err += diff if diff >= 0 else -diff
        if err < best_err:
            best_err = err
            best_d = d
    # Also compute normalized correlation at best_d
    e = e_approx + best_d
    num = den_a = den_b = 0.0
    for k in range(0, win):
        a = float(samples[s_approx + k])
        b = float(samples[e + k])
        num += a * b
        den_a += a * a
        den_b += b * b
    corr = num / math.sqrt(den_a * den_b) if (den_a > 0 and den_b > 0) else 0.0
    return e, corr


def extract_audio(work_dir: Path, out_dir: Path):
    out_dir.mkdir(parents=True, exist_ok=True)

    # Known exact frame budgets (intro+loop BGMs include +60f ~1.0s loop-2 overhang + margin)
    LOOP_OVERHANG_FRAMES = 60
    budgets = {
        0x90: 90, 0x93: 1940, 0x96: 1820, 0xA5: 610, 0xAF: 320,
        0x01: 45, 0x02: 50, 0x05: 35, 0x06: 45, 0x08: 50, 0x09: 45,
        0x0A: 45, 0x0B: 90, 0x0D: 65, 0x0E: 80, 0x0F: 210, 0x36: 110,
        0x3B: 65, 0xAC: 110, 0xF7: 160,
    }

    manifest = {
        "format": f"{SAMPLE_RATE} Hz, 16-bit signed PCM mono (FCEUX 2.8.1 --soundq 2)",
        "ntsc_fps": round(NTSC_FPS, 6),
        "samples_per_frame": round(SPF, 6),
        "tracks": [],
    }

    for stem, sid, kind, is_loop, notes in AUDIO_SPECS:
        raw_wav = work_dir / f"raw_{sid:02X}.wav"
        if raw_wav.exists():
            raw_wav.unlink()
        budget = budgets[sid]
        stdout = run_cmd([
            str(FCEUX_BIN), "--quiet", "--soundq", "2", "--soundrate", str(SAMPLE_RATE),
            "--soundrecord", str(raw_wav),
            "--loadlua", "tools/extract_audio.lua",
            "--luaargs", f"{sid:02X},{budget}",
            str(ROM_PATH),
        ])
        # Parse PLAY_OK line
        info = {}
        for line in stdout.splitlines():
            if line.startswith("PLAY_OK "):
                for tok in line.split()[1:]:
                    k, v = tok.split("=")
                    info[k] = None if v == "nil" else int(v, 16 if k == "id" else 10)
        assert info, f"Missing PLAY_OK for ${sid:02X}: {stdout}"

        samples = read_wav_i16(raw_wav)
        n = len(samples)
        # Find exact first active sample starting right at trigger frame (skip any power-on click)
        trig_f = info.get("trig") or 0
        scan_start = max(0, int((trig_f - 1) * SPF))
        lead_onset = scan_start
        for i in range(scan_start, n):
            if abs(samples[i]) > 8:
                lead_onset = max(scan_start, i - 16)
                break

        sf = info.get("sound_start")
        assert sf is not None, f"Missing sound_start for ${sid:02X}: {stdout}"

        loop_meta = {}
        if is_loop and info.get("loop_s") is not None and info.get("loop_e") is not None:
            # Anchor directly to sound_start (first frame where $ED02 ticks the active track),
            # NOT start (the silent frame where $EC1E only initializes RAM after $ED02).
            ls_f = info["loop_s"]
            le_f = info["loop_e"]
            ls_frames = ls_f - sf
            le_frames = le_f - sf
            loop_frames = le_f - ls_f
            # Keep exact integer NES-frame NTSC cycle length (do not shift via waveform correlation,
            # since free-running pulse/triangle phases differ and shifting drifts the beat over loops).
            ls_rel = int(round(ls_frames * SPF))
            le_rel = ls_rel + int(round(loop_frames * SPF))
            s_abs = lead_onset + ls_rel
            e_abs = lead_onset + le_rel
            _, corr = refine_loop_offset(samples, s_abs, e_abs, win=1024, search=0)

            native_loop = (ls_frames == 0)
            overhang_frames = 0 if native_loop else LOOP_OVERHANG_FRAMES
            overhang_samples = 0 if native_loop else int(round(overhang_frames * SPF))
            end_abs = e_abs + overhang_samples
            assert end_abs <= n, f"Raw WAV too short for ${sid:02X}: need {end_abs}, got {n}"

            trimmed = array.array("h", samples[lead_onset:end_abs])
            # Gentle 32-sample fade-out at EOF only (for intro+loop BGMs this is ~1.0s past loop_end,
            # never reached during GMS 1.4 seeking; for native-loop $0F it sits inside trailing silence).
            for k in range(min(32, len(trimmed))):
                idx = len(trimmed) - 1 - k
                trimmed[idx] = int(round(trimmed[idx] * (k / 32.0)))

            loop_meta = {
                "loops": True,
                "native_loop": native_loop,
                "sound_start_frame_nes": sf,
                "loop_start_frame_nes": ls_frames,
                "loop_end_frame_nes": le_frames,
                "loop_length_frames_nes": loop_frames,
                "overhang_frames_nes": overhang_frames,
                "loop_start_sample": ls_rel,
                "loop_end_sample": le_rel,
                "overhang_samples": overhang_samples,
                "loop_start_s": round(ls_rel / SAMPLE_RATE, 6),
                "loop_end_s": round(le_rel / SAMPLE_RATE, 6),
                "loop_seam_correlation": round(corr, 4),
            }
        else:
            # Trim trailing silence (keep ~25 ms decay after last sample > 12)
            tail = n
            for i in range(n - 1, lead_onset, -1):
                if abs(samples[i]) > 12:
                    tail = min(n, i + 1100)
                    break
            trimmed = array.array("h", samples[lead_onset:tail])
            # Gentle 32-sample fade-out on tail to eliminate any truncation click
            for k in range(min(32, len(trimmed))):
                idx = len(trimmed) - 1 - k
                trimmed[idx] = int(round(trimmed[idx] * (k / 32.0)))
            loop_meta = {
                "loops": False,
                "nes_stop_frame": info.get("stop"),
                "sound_frames_nes": (info["stop"] - sf) if info.get("stop") is not None else None,
            }

        out_wav = out_dir / f"{stem}.wav"
        write_wav_i16(out_wav, trimmed)
        peak = max((abs(x) for x in trimmed), default=0)
        rms = math.sqrt(sum(x * x for x in trimmed) / len(trimmed)) if trimmed else 0.0
        entry = {
            "gms_name": stem.replace("bgm_", "snd_bgm_").replace("sfx_", "snd_sfx_"),
            "file": f"assets/audio/{stem}.wav",
            "rom_id": f"${sid:02X}",
            "kind": kind,
            "samples": len(trimmed),
            "duration_s": round(len(trimmed) / SAMPLE_RATE, 4),
            "peak_i16": peak,
            "rms_i16": round(rms, 1),
            "notes": notes,
        }
        entry.update(loop_meta)
        manifest["tracks"].append(entry)
        print(f"  [audio] {stem}.wav  id=${sid:02X}  {entry['duration_s']:.3f}s  peak={peak}  rms={rms:.1f}"
              + (f"  loop=[{loop_meta['loop_start_s']:.4f}s, {loop_meta['loop_end_s']:.4f}s] corr={loop_meta['loop_seam_correlation']}" if loop_meta.get("loops") else ""))

    (out_dir / "audio_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--skip-map", action="store_true")
    ap.add_argument("--skip-audio", action="store_true")
    ap.add_argument("--audio-only", action="store_true")
    ap.add_argument("--work-dir", default="/tmp/g_re/build")
    args = ap.parse_args()

    assert ROM_PATH.exists(), f"Missing ROM: {ROM_PATH}"
    assert FCEUX_BIN.exists(), f"Missing headless FCEUX: {FCEUX_BIN}"

    work_dir = Path(args.work_dir)
    work_dir.mkdir(parents=True, exist_ok=True)

    rom = ROM_PATH.read_bytes()
    assert len(rom) == 65552 and rom[:4] == b"NES\x1a", "Unexpected iNES header"
    prg = rom[16:16 + 32768]
    chr_rom = rom[16 + 32768:16 + 65536]

    if args.audio_only:
        print("[1/1] Extracting 20 isolated Stage 1 & Core WAVs via headless FCEUX...")
        extract_audio(work_dir, REPO / "assets" / "audio")
        print("DONE.")
        return

    if not args.skip_map:
        print("[1/5] Dumping Stage 1 map & reference screenshots via headless FCEUX...")
        out = run_cmd([
            str(FCEUX_BIN), "--quiet", "--sound", "0",
            "--loadlua", "tools/dump_stage1_map.lua",
            "--luaargs", str(work_dir),
            str(ROM_PATH),
        ])
        print(" ", out.strip())
        assert "DUMP_OK" in out

    print("[2/5] Extracting FCEUX 2.8.1 default master palette...")
    master = extract_master_palette(work_dir / "ref_init.png", REPO / "assets" / "palette")

    print("[3/5] Extracting Stage 1 sprites & HUD strips...")
    spr_manifest = extract_sprites(prg, chr_rom, master, REPO / "assets" / "sprites")
    print(f"  Extracted {len(spr_manifest['sprites'])} sprite assets.")

    print("[4/5] Building Stage 1 stitched map, GMS 1.4 chunks, tilesets & GML data...")
    used_pairs, col_hex = extract_stage1_map(chr_rom, master, work_dir / "stage1_cols.bin", REPO / "assets" / "maps")
    extract_tilesets(chr_rom, master, REPO / "assets" / "tilesets", used_pairs)
    spawns, volc_triples, volc_seq = decode_stage1_spawns(prg)
    write_generated_gml(REPO / "gml" / "scripts", col_hex, spawns, volc_triples, volc_seq)
    print(f"  Unique Stage 1 (bank,tile,pal,bb) tiles: {len(used_pairs)}; spawns: {len(spawns)}")

    if not args.skip_audio:
        print("[5/5] Extracting 20 isolated Stage 1 & Core WAVs via headless FCEUX...")
        extract_audio(work_dir, REPO / "assets" / "audio")
    else:
        print("[5/5] Skipped audio extraction.")

    print("DONE.")


if __name__ == "__main__":
    main()
