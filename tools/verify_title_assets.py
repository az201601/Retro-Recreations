#!/usr/bin/env python3
"""Independent verification of the exported title_screen/ PNGs using GML-equivalent logic.

Loads the exported PNG files from disk (title_screen/assets/) and simulates obj_title's
Create / Step / Draw flow with draw_sprite(spr, subimg, x, y) subimage semantics and
scr_draw_smb_text using string_char_at / string_pos on global.smb_charset.

Compares against fresh FCEUX screenshots running the real ROM:
  - Title idle 1P across all 3 coin shimmer phases (0x27, 0x17, 0x07)
  - SELECT -> 2P cursor (menu_index=1) + key invariants (holding SELECT, UP/DOWN/A ignored)
  - START -> exact transition sequence -> WORLD 1-1 lives card -> room_goto trigger frame

Saves proof PNGs to captures/smb_ref/ (never inside title_screen/assets/).
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

from tools.fceux_client import FCEUX, DEFAULT_ROM  # noqa: E402
from tools.title_render import SMB_CHARSET_GML  # noqa: E402

ASSETS = REPO / "title_screen" / "assets"
PROOF_DIR = REPO / "captures" / "smb_ref"

# Exact layout constants mirrored by obj_title_Create.gml / obj_title_Draw.gml:
EDITION_DRAW_X, EDITION_DRAW_Y = 135, 49
CREDIT_DRAW_X, CREDIT_DRAW_Y = 13, 123
ROOM_W, ROOM_H = 256, 240
RGB_SKY_22 = (93, 150, 255)    # NES palette $22 (FCEUX master pal pm[0x22])
RGB_BLACK_0F = (0, 0, 0)      # NES palette $0F (pm[0x0F])

# Copyright tiles removed by design: ty=15 (y=120..127), tx=13..26 (x=104..215)
def copyright_mask():
    m = [[False] * ROOM_W for _ in range(ROOM_H)]
    for y in range(120, 128):
        for x in range(104, 216):
            m[y][x] = True
    return m

COPYRIGHT_RECT = (104, 120, 216, 128)  # (x0, y0, x1_exclusive, y1_exclusive)


class AssetSet:
    def __init__(self):
        self.bg = Image.open(ASSETS / "spr_bg_title.png")
        self.mario = Image.open(ASSETS / "spr_mario_stand.png").convert("RGBA")
        self.cursor = Image.open(ASSETS / "spr_cursor.png").convert("RGBA")
        self.coin_strip = Image.open(ASSETS / "spr_coin.png").convert("RGBA")
        self.font_strip = Image.open(ASSETS / "spr_smb_font.png").convert("RGBA")
        self.edition = Image.open(ASSETS / "spr_title_edition.png").convert("RGBA")
        self.credit = Image.open(ASSETS / "spr_title_credit.png").convert("RGBA")

        assert self.bg.size == (256, 240) and self.bg.mode == "RGB"
        assert self.mario.size == (16, 16)
        assert self.cursor.size == (8, 8)
        assert self.coin_strip.size == (32, 8)
        assert self.font_strip.size == (512, 8)
        assert self.edition.size == (68, 8), self.edition.size
        assert self.credit.size == (230, 8), self.credit.size


class ObjTitleSim:
    """Python twin of title_screen/gml/obj_title_Create.gml / Step.gml / Draw.gml."""

    def __init__(self, assets):
        self.a = assets
        # --- Create event state ---
        self.START_KEY = "START"       # vk_enter in GML
        self.SELECT_KEY = "SELECT"     # vk_shift in GML
        self.menu_index = 0            # 0 = 1 PLAYER GAME, 1 = 2 PLAYER GAME
        self.coin_t = 0                # 0..47 shimmer timer
        self.coin_sub = 0              # current coin subimage (0, 1 or 2)
        self.phase = 0                 # 0 = title screen, 1 = START transition sequence
        self.sk = 0                    # sequence frame counter (sk = k - 1 in NES notation)
        self.target_room = "rm_world1_1"
        self.rooms_goto_called = []    # log of room names passed to room_goto()

    def step(self, pressed_keys=()):
        pressed = set(pressed_keys)  # models keyboard_check_pressed(...) (edge-triggered per frame)
        if self.rooms_goto_called:
            return
        if self.phase == 0:
            # Title idle
            self.coin_t = (self.coin_t + 1) % 48
            if self.coin_t < 24:
                self.coin_sub = 0
            elif self.coin_t < 32:
                self.coin_sub = 1
            elif self.coin_t < 40:
                self.coin_sub = 2
            else:
                self.coin_sub = 1

            if self.SELECT_KEY in pressed:
                self.menu_index = 1 - self.menu_index

            if self.START_KEY in pressed:
                self.phase = 1
                self.sk = 0
        else:
            self.sk += 1
            if self.sk >= 145:
                self.rooms_goto_called.append(self.target_room)  # room_goto(target_room)

    def draw_smb_sprite(self, canvas, sub, x, y):
        # draw_sprite(spr_smb_font, sub, x, y) for 8x8 uncropped frames
        sub_im = self.a.font_strip.crop((sub * 8, 0, sub * 8 + 8, 8))
        canvas.paste(sub_im, (x, y), sub_im)

    def scr_draw_smb_text(self, canvas, text, x, y):
        # Mirror of scr_draw_smb_text.gml using string_char_at + string_pos on global.smb_charset
        xx = x
        for i in range(1, len(text) + 1):
            ch = text[i - 1]  # string_char_at(text, i)
            if ch != " ":
                pos = SMB_CHARSET_GML.find(ch)  # 0-based find -> string_pos gives pos+1
                idx = (pos + 1) - 1             # string_pos(...) - 1
                if idx >= 0:
                    self.draw_smb_sprite(canvas, idx, xx, y)
            xx += 8

    def draw(self):
        canvas = Image.new("RGB", (ROOM_W, ROOM_H), RGB_BLACK_0F)

        def draw_title_base(draw_mario_flag):
            canvas.paste(self.a.bg, (0, 0))
            coin_im = self.a.coin_strip.crop((self.coin_sub * 8, 0, self.coin_sub * 8 + 8, 8))
            canvas.paste(coin_im, (88, 24), coin_im)
            if draw_mario_flag:
                canvas.paste(self.a.mario, (40, 193), self.a.mario)
            cur_x = 72
            cur_y = 144 + 16 * self.menu_index
            canvas.paste(self.a.cursor, (cur_x, cur_y), self.a.cursor)
            canvas.paste(self.a.edition, (EDITION_DRAW_X, EDITION_DRAW_Y), self.a.edition)
            canvas.paste(self.a.credit, (CREDIT_DRAW_X, CREDIT_DRAW_Y), self.a.credit)

        if self.phase == 0:
            draw_title_base(True)
        else:
            if self.sk <= 2:
                draw_title_base(self.sk == 0)
            elif self.sk == 3:
                canvas = Image.new("RGB", (ROOM_W, ROOM_H), RGB_SKY_22)
            elif self.sk <= 8:
                canvas = Image.new("RGB", (ROOM_W, ROOM_H), RGB_BLACK_0F)
            else:
                # Intro card sk = 9..144 (136 frames)
                canvas = Image.new("RGB", (ROOM_W, ROOM_H), RGB_BLACK_0F)
                self.scr_draw_smb_text(canvas, "MARIO", 24, 16)
                self.scr_draw_smb_text(canvas, "000000", 24, 24)
                coin_card = self.a.coin_strip.crop((3 * 8, 0, 4 * 8, 8))
                canvas.paste(coin_card, (88, 24), coin_card)   # draw_sprite(spr_coin, 3, 88, 24)
                self.draw_smb_sprite(canvas, 63, 96, 24)       # draw_sprite(spr_smb_font, 63, 96, 24) -> x
                self.scr_draw_smb_text(canvas, "00", 104, 24)
                self.scr_draw_smb_text(canvas, "WORLD", 144, 16)
                self.scr_draw_smb_text(canvas, "1-1", 152, 24)
                self.scr_draw_smb_text(canvas, "TIME", 200, 16)
                self.scr_draw_smb_text(canvas, "WORLD 1-1", 88, 80)
                canvas.paste(self.a.mario, (96, 105), self.a.mario)
                self.draw_smb_sprite(canvas, 63, 120, 112)     # draw_sprite(spr_smb_font, 63, 120, 112) -> x
                self.scr_draw_smb_text(canvas, "3", 144, 112)
        return canvas.convert("RGB")


COPYRIGHT_BOX = (104, 120, 215, 127)          # inclusive x0,y0,x1,y1 of removed 14 copyright tiles
EDITION_BOX = (135, 49, 202, 56)              # exact bounding box of spr_title_edition
CREDIT_BOX = (13, 123, 242, 130)              # exact bounding box of spr_title_credit (x=13..242, ink y=123..130)


def diff_count(a_img, b_img, exclude_boxes=()):
    w, h = a_img.size
    ap = a_img.load()
    bp = b_img.load()
    n = 0
    sample = []
    for y in range(h):
        for x in range(w):
            skip = False
            for (x0, y0, x1, y1) in exclude_boxes:
                if x0 <= x <= x1 and y0 <= y <= y1:
                    skip = True
                    break
            if skip:
                continue
            if ap[x, y] != bp[x, y]:
                n += 1
                if len(sample) < 8:
                    sample.append((x, y, ap[x, y], bp[x, y]))
    return n, sample


def check_bg_title_clean(st_assets):
    """Verify the background sprite itself (no custom overlays) has only sky in copyright cells."""
    bad = 0
    px = st_assets.bg.load()
    for y in range(120, 128):
        for x in range(104, 216):
            if tuple(px[x, y]) != RGB_SKY_22:
                bad += 1
    return bad


def find_fceux_frame_with_coin_pal(emu, target_p13, max_steps=120):
    for _ in range(max_steps):
        emu.step(1)
        if emu.palette()[13] == target_p13:
            return emu
    raise RuntimeError(f"PALRAM[13] never became {hex(target_p13)}")


def main():
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    a = AssetSet()
    print("Loaded all exported PNG assets from", ASSETS)
    print("Checking key sprite pixel indices via sim charset...")
    for ch in ("0", "9", "A", "Z", "a", "z", "-"):
        pos = SMB_CHARSET_GML.find(ch) + 1
        print(f"  '{ch}' -> string_pos={pos}, sprite subimg={pos - 1}")
    assert SMB_CHARSET_GML == "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-"
    assert len(SMB_CHARSET_GML) == 63

    # --- Test 1: Title idle 1P vs FCEUX across all 3 coin shimmer phases ---
    print("\n[Test 1] Title idle 1P vs FCEUX (all 3 coin phases):")
    with FCEUX(DEFAULT_ROM) as emu:
        emu.load()
        emu.step(90)
        for p13, coin_t_target, label in [(0x27, 0, "sub0 (0x27)"), (0x17, 24, "sub1 (0x17)"), (0x07, 32, "sub2 (0x07)")]:
            find_fceux_frame_with_coin_pal(emu, p13)
            shot_path = f"/tmp/verify_fceux_title_{p13:02x}.png"
            emu.screenshot(shot_path)
            fceux_im = Image.open(shot_path).convert("RGB")

            sim = ObjTitleSim(a)
            # Step until sim coin_t matches chosen phase slot (mimic running title for coin_t_target Steps)
            for _ in range(coin_t_target):
                sim.step()  # phase==0 increments coin_t and updates coin_sub
            # Ensure sim.coin_sub corresponds to this PALRAM[13]:
            expected_sub = {0x27: 0, 0x17: 1, 0x07: 2}[p13]
            assert sim.coin_sub == expected_sub, (hex(p13), sim.coin_sub, sim.coin_t)
            sim_im = sim.draw()

            # 1) Pure authentic BG layers (bg + coin + Mario + cursor) vs FCEUX: 0 diff outside copyright,
            #    and bg_title.png itself is pure NES sky 0x22 inside all 14 copyright cells.
            pure_im = sim_im.copy()
            # Build bg-only sim (without edition/credit) explicitly:
            pure_im = Image.new("RGB", (256, 240))
            pure_im.paste(a.bg, (0, 0))
            coin_im = a.coin_strip.crop((sim.coin_sub * 8, 0, sim.coin_sub * 8 + 8, 8))
            pure_im.paste(coin_im, (88, 24), coin_im)
            pure_im.paste(a.mario, (40, 193), a.mario)
            pure_im.paste(a.cursor, (72, 144), a.cursor)
            d_bg_out, sample_bg = diff_count(pure_im, fceux_im, exclude_boxes=(COPYRIGHT_BOX,))
            bg_non_sky = check_bg_title_clean(a)

            # 2) Full layout (adds Kiwi Edition + credit over board/below board) vs FCEUX:
            #    0 diff outside the intentional custom-draw regions.
            d_full_out, sample_full = diff_count(
                sim_im, fceux_im, exclude_boxes=(COPYRIGHT_BOX, EDITION_BOX, CREDIT_BOX)
            )
            print(f"  PALRAM[13]={hex(p13)} ({label}): authentic bg+coin+mario+cursor diff vs NES outside copyright = {d_bg_out}; non-sky px in bg copyright cells = {bg_non_sky}; full layout diff outside custom regions = {d_full_out}")
            if sample_bg or sample_full:
                print("    bg sample:", sample_bg, "full sample:", sample_full)
            assert d_bg_out == 0 and bg_non_sky == 0 and d_full_out == 0

    # Save showcase 1P image at sub0 + credit + tag
    sim1 = ObjTitleSim(a)
    sim1.coin_t = 0
    sim1.coin_sub = 0
    sim1.draw().save(PROOF_DIR / "verify_title_1p.png")

    # --- Test 2: SELECT toggles menu_index and other keys ignored ---
    print("\n[Test 2] SELECT / UP / DOWN / A behavior:")
    sim = ObjTitleSim(a)
    sim.step(["UP", "DOWN"])  # not realistic same-frame, test individually below
    sim = ObjTitleSim(a)
    for k in ("UP", "DOWN", "A"):
        for _ in range(3):
            sim.step([k])
    assert sim.menu_index == 0, "UP/DOWN/A must not change menu_index"
    sim.step(["SELECT"])      # 1 frame edge press -> toggles to 1
    assert sim.menu_index == 1
    for _ in range(10):
        sim.step([])          # holding SELECT (no edge -> pressed_keys empty) must NOT toggle again
    assert sim.menu_index == 1
    sim.step(["SELECT"])      # next press -> toggles back to 0
    assert sim.menu_index == 0
    # Set to 2P (menu_index=1) for FCEUX visual compare:
    sim.step(["SELECT"])
    assert sim.menu_index == 1

    with FCEUX(DEFAULT_ROM) as emu:
        emu.load()
        emu.step(120)
        emu.step_pad(2, ["SELECT"])
        emu.pad(0)
        emu.step(5)
        assert emu.ram_byte(0x077A) in (0, 1)
        p13 = emu.palette()[13]
        sub_map = {0x27: (0, 0), 0x17: (24, 1), 0x07: (32, 2)}
        # Pick exact coin_t for current PALRAM[13]:
        sim.coin_t = {0x27: 0, 0x17: 24, 0x07: 32}[p13]
        sim.coin_sub = {0x27: 0, 0x17: 1, 0x07: 2}[p13]
        # Also test if PALRAM[13] is in the second 0x17 run (sim uses same subimg 1, so identical!)
        emu.screenshot("/tmp/verify_fceux_title_2p.png")
        fceux_2p = Image.open("/tmp/verify_fceux_title_2p.png").convert("RGB")
        sim_2p = sim.draw()
        pure_2p = Image.new("RGB", (256, 240))
        pure_2p.paste(a.bg, (0, 0))
        coin_im = a.coin_strip.crop((sim.coin_sub * 8, 0, sim.coin_sub * 8 + 8, 8))
        pure_2p.paste(coin_im, (88, 24), coin_im)
        pure_2p.paste(a.mario, (40, 193), a.mario)
        pure_2p.paste(a.cursor, (72, 160), a.cursor)
        d_bg_out, sample_bg = diff_count(pure_2p, fceux_2p, exclude_boxes=(COPYRIGHT_BOX,))
        d_full_out, sample_full = diff_count(sim_2p, fceux_2p, exclude_boxes=(COPYRIGHT_BOX, EDITION_BOX, CREDIT_BOX))
        print(f"  2P cursor (72,160), menu_index=1, PALRAM[13]={hex(p13)}: pure bg diff outside copyright = {d_bg_out}, full layout diff outside custom regions = {d_full_out} (expect 0)")
        if sample_bg or sample_full:
            print("    samples:", sample_bg, sample_full)
        assert d_bg_out == 0 and d_full_out == 0
        sim_2p.save(PROOF_DIR / "verify_title_2p.png")

    # --- Test 3: Full START sequence timeline + room_goto ---
    print("\n[Test 3] START -> title hold -> sky -> black -> WORLD 1-1 card -> room_goto(rm_world1_1):")
    sim = ObjTitleSim(a)
    # Advance a few idle frames first so coin_t is non-zero (tests coin freeze at press value)
    for _ in range(7):
        sim.step([])

    fceux_shots = {}
    capture_ks = {1, 2, 3, 4, 5, 9, 10, 40, 100, 145, 146}
    with FCEUX(DEFAULT_ROM) as emu:
        emu.load()
        emu.step(200)
        emu.step_pad(1, ["START"])   # 1 frame with START pressed = NES k=1
        emu.pad(0)
        if 1 in capture_ks:
            emu.screenshot("/tmp/fceux_k_1.png")
            fceux_shots[1] = Image.open("/tmp/fceux_k_1.png").convert("RGB")
        for k in range(2, max(capture_ks) + 1):
            emu.step(1)
            if k in capture_ks:
                p = f"/tmp/fceux_k_{k}.png"
                emu.screenshot(p)
                fceux_shots[k] = Image.open(p).convert("RGB")

    # Simulate press START at our frame -> press frame has sk=0 drawn after Step
    sim_frames = {}
    sim.step(["START"])
    # coin_t increments once per title Step including the START press frame (7 idle Steps + press = 8)
    assert sim.phase == 1 and sim.sk == 0 and sim.coin_t == 8
    sim_frames[0] = sim.draw()
    drawn_sk_values = [sim.sk]

    while not sim.rooms_goto_called:
        sim.step([])
        if sim.rooms_goto_called:
            break
        sim_frames[sim.sk] = sim.draw()
        drawn_sk_values.append(sim.sk)

    assert drawn_sk_values == list(range(145)), (len(drawn_sk_values), drawn_sk_values[:5], drawn_sk_values[-5:])
    assert sim.rooms_goto_called == ["rm_world1_1"]
    print("  Sim drew sk=0..144 (145 frames total): sk=0..2 title (3f), sk=3 sky (1f), sk=4..8 black (5f), sk=9..144 card (136f); then room_goto('rm_world1_1').")

    # Compare sim sk (= k-1) vs FCEUX k:
    # sk=0..2 -> ignore copyright box only (NES draws copyright there during hold frames; our design removes it permanently)
    for k in (1, 2, 3):
        sk = k - 1
        sim_im = sim_frames[sk]
        n_out, sample = diff_count(sim_im, fceux_shots[k], exclude_boxes=(COPYRIGHT_BOX, EDITION_BOX, CREDIT_BOX))
        n_bg, _ = check_bg_title_clean(a), None
        print(f"  Hold frame k={k} (sk={sk}): diff outside copyright/edition/credit boxes = {n_out} (expect 0)")
        if sample:
            print("    sample:", sample)
        assert n_out == 0

    # k=4 (sky), k=5 & k=9 (black): expect 0 diff EVERYWHERE on full 256x240
    for k in (4, 5, 9):
        sk = k - 1
        n_all, sample = diff_count(sim_frames[sk], fceux_shots[k])
        print(f"  Transition frame k={k} (sk={sk}): full-screen diff = {n_all} (expect 0)")
        if sample:
            print("    sample:", sample)
        assert n_all == 0

    # Intro card k=10..145 (sk=9..144): compare ALL 61,440 pixels -> expect 0 diff!
    for k in (10, 40, 100, 145):
        sk = k - 1
        n_all, sample = diff_count(sim_frames[sk], fceux_shots[k])
        print(f"  Lives card frame k={k} (sk={sk}): full-screen diff = {n_all} (expect 0)")
        if sample:
            print("    sample:", sample)
        assert n_all == 0

    # Save standalone verified card image + side-by-side comparison sheet:
    sim_frames[39].save(PROOF_DIR / "verify_intro_card.png")
    show = [
        ("k=1 (sk=0) Hold", 0, 1),
        ("k=2 (sk=1) Hide Mario", 1, 2),
        ("k=4 (sk=3) Sky", 3, 4),
        ("k=5 (sk=4) Black", 4, 5),
        ("k=40 (sk=39) Card", 39, 40),
        ("k=145 (sk=144) Card", 144, 145),
    ]
    cols = len(show)
    PW1, PH1 = 256, 240  # 1:1 native pixels for sharpest visual inspection
    rowlab_w, head_h, gap = 128, 34, 12
    W = rowlab_w + cols * (PW1 + gap) + gap
    y_f = head_h + gap
    y_s = y_f + PH1 + 30 + gap
    H = y_s + PH1 + 34
    sheet = Image.new("RGB", (W, H), (20, 20, 26))
    dr = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)
    fs = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
    dr.text((10, y_f + PH1 // 2 - 8), "FCEUX", font=fb, fill=(180, 220, 255))
    dr.text((10, y_s + PH1 // 2 - 8), "Sim(PNG)", font=fb, fill=(180, 255, 180))
    for j, (label, sk, kk) in enumerate(show):
        xx = rowlab_w + j * (PW1 + gap)
        dr.text((xx + 2, 9), label, font=fb, fill=(255, 220, 120))
        sheet.paste(fceux_shots[kk], (xx, y_f))
        sheet.paste(sim_frames[sk], (xx, y_s))
        cap_f = f"FCEUX k={kk}" + (" (NES keeps ©)" if kk in (1, 2) else "")
        dr.text((xx + 2, y_f + PH1 + 6), cap_f, font=fs, fill=(210, 210, 220))
        dr.text((xx + 2, y_s + PH1 + 6), f"Sim sk={sk} (clean)", font=fs, fill=(180, 255, 180))
    sheet.save(PROOF_DIR / "verify_sequence_sheet.png")
    print("\nALL VERIFICATION CHECKS PASSED!")
    print("Proof PNGs saved in", PROOF_DIR)


if __name__ == "__main__":
    main()
