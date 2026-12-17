#!/usr/bin/env python3
"""
verify_extract.py — Verifies extracted Stage 1 assets against headless FCEUX references.
Also renders /tmp/g_re/verify_sprites.png and /tmp/g_re/verify_hud.png for visual inspection.
"""

import argparse
import json
import math
import wave
from pathlib import Path
from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--work-dir", default="/tmp/g_re/build")
    args = ap.parse_args()
    work_dir = Path(args.work_dir)
    errors = []

    # 1. Palette check
    pal_bin = REPO / "assets/palette/fceux_default.pal"
    assert pal_bin.stat().st_size == 192, f"Bad pal size: {pal_bin.stat().st_size}"
    print("[OK] Palette fceux_default.pal (192 bytes)")

    # 2. Pixel-compare Stage 1 playfield against FCEUX BG-only reference PNGs
    pf = Image.open(REPO / "assets/maps/stage1_playfield.png").convert("RGB")
    assert pf.size == (3840, 209), f"Unexpected playfield size {pf.size}"
    p0 = Image.open(REPO / "assets/maps/stage1_playfield_chunks/bg_stage1_part0.png")
    p1 = Image.open(REPO / "assets/maps/stage1_playfield_chunks/bg_stage1_part1.png")
    assert p0.size == (2048, 209) and p1.size == (1792, 209)
    print(f"[OK] Playfield {pf.size} and 2048px-safe chunks {p0.size} + {p1.size}")

    for ref_path in sorted(work_dir.glob("ref_bg_*.png")):
        sc_hex = ref_path.stem.split("_")[-1]
        sc = int(sc_hex, 16)
        ref = Image.open(ref_path).convert("RGB")
        oam_path = ref_path.with_suffix(".oam")
        spr_mask = bytearray(256 * 209)
        if oam_path.exists():
            oam = oam_path.read_bytes()
            for base in range(0, len(oam), 256):
                for k in range(1, 64):
                    sy = oam[base + k * 4] + 1
                    sx = oam[base + k * 4 + 3]
                    if sy >= 209 or sy < -16:
                        continue
                    for dy in range(0, 16):
                        py = sy + dy
                        if 0 <= py < 209:
                            for dx in range(0, 8):
                                px = sx + dx
                                if 0 <= px < 256:
                                    spr_mask[py * 256 + px] = 1
        crop = pf.crop((sc, 0, sc + 256, 209))
        checked = 0
        mismatches = 0
        first_mm = None
        for y in range(209):
            for x in range(256):
                if spr_mask[y * 256 + x]:
                    continue
                checked += 1
                a = crop.getpixel((x, y))
                b = ref.getpixel((x, y))
                if a != b:
                    mismatches += 1
                    if first_mm is None:
                        first_mm = (x, y, a, b)
        status = f"EXACT ({checked} unoccluded px)" if mismatches == 0 else f"DIFF({mismatches}/{checked} px, first={first_mm})"
        print(f"  map vs {ref_path.name} (sc=${sc:04X}): {status}")
        if mismatches > 0:
            errors.append(f"Map mismatch at sc=${sc:04X}: {mismatches} px, first={first_mm}")

    # 3. Verify all sprites exist, have exact strip widths, RGBA mode, non-empty pixels
    s_man = json.loads((REPO / "assets/sprites/sprites_manifest.json").read_text())
    entries = s_man["sprites"]
    print(f"[INFO] Checking {len(entries)} sprite entries...")
    # Render verification contact sheet
    sheet_w = 1024
    rows_im = []
    cur_x, cur_y, row_h = 8, 8, 0
    placed = []
    for e in entries:
        fp = REPO / e["file"]
        if not fp.exists():
            errors.append(f"Missing sprite: {e['file']}")
            continue
        im = Image.open(fp)
        if im.mode != "RGBA":
            errors.append(f"Non-RGBA sprite: {e['file']} ({im.mode})")
        if im.width != e["strip_width"] or im.height != e["strip_height"]:
            errors.append(f"Bad size {e['file']}: {im.size} != ({e['strip_width']},{e['strip_height']})")
        # Ensure non-empty
        if im.getbbox() is None:
            errors.append(f"Empty sprite: {e['file']}")
        box_w = max(im.width + 16, len(e["gms_name"]) * 6 + 10)
        box_h = im.height + 24
        if cur_x + box_w > sheet_w - 8:
            cur_x = 8
            cur_y += row_h + 6
            row_h = 0
        placed.append((cur_x, cur_y, box_w, box_h, e, im))
        cur_x += box_w + 6
        row_h = max(row_h, box_h)

    sheet = Image.new("RGB", (sheet_w, cur_y + row_h + 12), (32, 32, 48))
    dr = ImageDraw.Draw(sheet)
    for bx, by, bw, bh, e, im in placed:
        dr.rectangle([bx, by, bx + bw - 1, by + bh - 1], outline=(70, 70, 96))
        dr.text((bx + 3, by + 2), f"{e['gms_name']} ({e['frames']}f)", fill=(220, 220, 230))
        ix, iy = bx + 4, by + 16
        # Checkerboard behind sprite to prove alpha transparency
        for cy in range(0, im.height, 4):
            for cx in range(0, im.width, 4):
                c = (52, 52, 68) if ((cx // 4 + cy // 4) % 2 == 0) else (40, 40, 56)
                dr.rectangle([ix + cx, iy + cy, min(ix + im.width - 1, ix + cx + 3), min(iy + im.height - 1, iy + cy + 3)], fill=c)
        sheet.paste(im, (ix, iy), im)
        # Frame dividers
        for f in range(1, e["frames"]):
            fx = ix + f * e["frame_width"]
            dr.line([fx, iy, fx, iy + im.height - 1], fill=(120, 180, 120))
        # Origin crosshair on frame 0 (if inside)
        ox = ix + e["xorig"]
        oy = iy + e["yorig"]
        if bx <= ox < bx + bw and by <= oy < by + bh:
            dr.line([ox - 2, oy, ox + 2, oy], fill=(255, 60, 60))
            dr.line([ox, oy - 2, ox, oy + 2], fill=(255, 60, 60))
    out_sheet = work_dir.parent / "verify_sprites.png"
    sheet.save(out_sheet)
    print(f"[OK] Saved sprite verification sheet: {out_sheet} {sheet.size}")

    # 4. Also render a compact 4-strip overview of stage1_playfield + trees overlay
    ov_w = 1024
    ov = Image.new("RGB", (ov_w, 4 * 213), (24, 24, 24))
    ov_col = Image.open(REPO / "assets/maps/stage1_collision_overlay.png").convert("RGB")
    for s in range(4):
        x0 = s * ov_w
        if x0 < pf.width:
            ov.paste(ov_col.crop((x0, 0, min(pf.width, x0 + ov_w), 209)), (0, s * 213))
    ov.save(work_dir.parent / "verify_map.png")

    # 5. Verify all 20 WAVs
    a_man = json.loads((REPO / "assets/audio/audio_manifest.json").read_text())
    spf = 44100.0 / (1789772.7272727273 / 29780.5)
    total_audio_bytes = 0
    for t in a_man["tracks"]:
        wp = REPO / t["file"]
        if not wp.exists():
            errors.append(f"Missing wav: {t['file']}")
            continue
        total_audio_bytes += wp.stat().st_size
        with wave.open(str(wp), "rb") as wf:
            if wf.getnchannels() != 1 or wf.getsampwidth() != 2 or wf.getframerate() != 44100:
                errors.append(f"Bad wav format: {t['file']}")
            if wf.getnframes() != t["samples"]:
                errors.append(f"Bad wav frame count: {t['file']}")
        if t["peak_i16"] < 100 or t["rms_i16"] < 100:
            errors.append(f"Silent wav: {t['file']}")
        if t["peak_i16"] >= 32767:
            errors.append(f"Clipped wav: {t['file']} (peak={t['peak_i16']})")
        if t.get("loops"):
            ls, le = t["loop_start_sample"], t["loop_end_sample"]
            ov = t.get("overhang_samples", 0)
            if not (0 <= ls < le and le + ov == t["samples"]):
                errors.append(f"Bad loop points/overhang: {t['file']}")
            exp_len = int(round(t["loop_length_frames_nes"] * spf))
            if abs((le - ls) - exp_len) > 1:
                errors.append(f"Loop length drift in {t['file']}: {le - ls} != {exp_len}")
            if t.get("native_loop"):
                if ls != 0 or ov != 0:
                    errors.append(f"Native loop must start at 0 with no overhang: {t['file']}")
            elif ov < int(round(30 * spf)):
                errors.append(f"Intro+loop BGM missing safety overhang: {t['file']} ({ov} smp)")
    print(f"[OK] Verified {len(a_man['tracks'])} WAVs ({total_audio_bytes / (1024*1024):.2f} MB total)")

    # 6. Verify tilesets
    for fn in ["bg_stage1_tileset_pal0.png", "bg_stage1_tileset_pal1.png", "bg_stage1_tileset_pal2.png",
               "bg_stage1_tileset_pal3.png", "bg_stage1_tileset_combined.png",
               "bg_hud_tileset_pal0.png", "bg_hud_tileset_pal1.png"]:
        tp = REPO / "assets/tilesets" / fn
        assert tp.exists(), f"Missing {tp}"
    print("[OK] Verified 7 tileset PNGs")

    # 7. Also verify no .gmx / .project.gmx files exist
    bad = list(REPO.rglob("*.gmx"))
    if bad:
        errors.append(f"Forbidden .gmx files found: {bad}")

    if errors:
        print(f"\nFAILURES ({len(errors)}):")
        for err in errors:
            print("  -", err)
        raise SystemExit(1)
    print("\nALL CHECKS PASSED.")


if __name__ == "__main__":
    main()
