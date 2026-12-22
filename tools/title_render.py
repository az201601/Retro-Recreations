"""Pixel-exact Python helpers for SMB1 title screen and WORLD 1-1 lives card.

All background tiles, palettes, OAM and master RGB values come from FCEUX running
the real ROM. Compositing model here is verified to match FCEUX's XBuf & 0x3F and
screenshot() PNG RGB with 0 mismatches.
"""

from pathlib import Path
from PIL import Image

from tools.fceux_client import FCEUX, DEFAULT_ROM
from tools import title_font as tf

# Font order for spr_smb_font (64 subimages, 0-based):
# frames 0..9   = '0'..'9'  (BG tiles 0x00..0x09)
# frames 10..35 = 'A'..'Z'  (BG tiles 0x0A..0x23)
# frames 36..61 = 'a'..'z'  (custom lowercase 8x8, baseline row 6)
# frame  62     = '-'       (BG tile 0x28)
# frame  63     = multiplication cross (BG tile 0x29) -- pure ASCII GML avoids non-ASCII literals
SMB_CHARSET_GML = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-"
assert len(SMB_CHARSET_GML) == 63
SMB_FONT_ORDER = [c for c in SMB_CHARSET_GML] + ["MULT"]  # 64 entries; "MULT" is frame 63

CREDIT_TEXT = "A Fan Project by KiwiTasticStreamer"

# Nametable cells (tx, ty) blanked to sky tile 0x24 when making bg_title:
# - copyright row ty=15, tx=13..26 ("(C)1985 NINTENDO" incl. symbol and NINTENDO)
# - mushroom cursor cells tx=9 on ty=18 and ty=20 (drawn by spr_cursor instead)
# - HUD coin icon cell tx=11, ty=3 (drawn by spr_coin so it can shimmer)
BG_TITLE_CLEAR_CELLS = (
    [(tx, 15) for tx in range(13, 27)]
    + [(9, 18), (9, 20), (11, 3)]
)


def tile_c(chr4k, tid, flipx=False, flipy=False):
    """8x8 color-index matrix (0..3) from a 4 KB pattern-table byte slice (offset 0)."""
    base = tid * 16
    out = [[0] * 8 for _ in range(8)]
    for py in range(8):
        yy = 7 - py if flipy else py
        b0 = chr4k[base + yy]
        b1 = chr4k[base + 8 + yy]
        for px in range(8):
            xx = 7 - px if flipx else px
            out[py][px] = ((b0 >> (7 - xx)) & 1) | (((b1 >> (7 - xx)) & 1) << 1)
    return out


def fetch_title_state():
    """Run real ROM in FCEUX to frame 200 (settled title) and dump VRAM/OAM/palette."""
    with FCEUX(DEFAULT_ROM) as emu:
        emu.load()
        emu.step(200)
        st = {
            "nt": list(emu.ppu_read(0x2000, 1024)),
            "bg_chr": bytes(emu.ppu_read(0x1000, 0x1000)),
            "spr_chr": bytes(emu.ppu_read(0x0000, 0x1000)),
            "pal": list(emu.palette()),
            "pm": [tuple(int(v) for v in p) for p in emu.pal_master()],
            "oam": list(emu.oam()),
        }
    return st


def attr_pal(nt, tx, ty):
    ab = nt[960 + (ty // 4) * 8 + (tx // 4)]
    shift = ((ty % 4) // 2) * 4 + ((tx % 4) // 2) * 2
    return (ab >> shift) & 3


def render_bg_from_nt(st, clear_cells=()):
    """Render 256x240 RGB image from BG nametable only (no sprites)."""
    nt = st["nt"]
    clear = set(clear_cells)
    bg_chr = st["bg_chr"]
    pal = st["pal"]
    pm = st["pm"]
    im = Image.new("RGB", (256, 240))
    px = im.load()
    tiles_cache = {}
    for ty in range(30):
        for tx in range(32):
            tid = 0x24 if (tx, ty) in clear else nt[ty * 32 + tx]
            if tid not in tiles_cache:
                tiles_cache[tid] = tile_c(bg_chr, tid)
            rows = tiles_cache[tid]
            pg = attr_pal(nt, tx, ty)
            for py in range(8):
                for x_off in range(8):
                    c = rows[py][x_off]
                    nes_col = pal[0] if c == 0 else pal[pg * 4 + c]
                    px[tx * 8 + x_off, ty * 8 + py] = tuple(pm[nes_col])
    return im


def make_bg_title(st):
    return render_bg_from_nt(st, clear_cells=BG_TITLE_CLEAR_CELLS)


def make_mario_stand(st):
    """16x16 RGBA standing Mario (SPR pattern table $0000, SPR palette 0)."""
    spr_chr = st["spr_chr"]
    pal = st["pal"]
    pm = st["pm"]
    cols = {}
    for c in (1, 2, 3):
        cols[c] = tuple(pm[pal[16 + c]]) + (255,)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = im.load()
    # Layout from OAM #5..#8 (oam_y=192 -> screen y=193, oam_y=200 -> screen y=201):
    # top row: tile 0x3A at x+0, tile 0x37 at x+8; bottom row: 0x4F at x+0, 0x4F flipX at x+8
    parts = [
        (0, 0, tile_c(spr_chr, 0x3A)),
        (8, 0, tile_c(spr_chr, 0x37)),
        (0, 8, tile_c(spr_chr, 0x4F)),
        (8, 8, tile_c(spr_chr, 0x4F, flipx=True)),
    ]
    for ox, oy, rows in parts:
        for py in range(8):
            for x_off in range(8):
                c = rows[py][x_off]
                if c != 0:
                    px[ox + x_off, oy + py] = cols[c]
    return im


def make_cursor(st):
    """8x8 RGBA mushroom cursor (BG tile 0xCE in BG palette 1)."""
    rows = tile_c(st["bg_chr"], 0xCE)
    pal, pm = st["pal"], st["pm"]
    cols = {c: tuple(pm[pal[4 + c]]) + (255,) for c in (1, 2, 3)}
    im = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    px = im.load()
    for py in range(8):
        for x_off in range(8):
            c = rows[py][x_off]
            if c != 0:
                px[x_off, py] = cols[c]
    return im


def fetch_card_state(k=40):
    """Run real ROM fresh boot -> 200 idle frames -> START (1 frame) -> release -> k=k frames total.
    Returns card nametable, palettes and master RGB."""
    with FCEUX(DEFAULT_ROM) as emu:
        emu.load()
        emu.step(200)
        emu.step_pad(1, ["START"])
        emu.pad(0)
        if k > 1:
            emu.step(k - 1)
        return {
            "k": k,
            "nt": list(emu.ppu_read(0x2000, 1024)),
            "bg_chr": bytes(emu.ppu_read(0x1000, 0x1000)),
            "spr_chr": bytes(emu.ppu_read(0x0000, 0x1000)),
            "pal": list(emu.palette()),
            "pm": [tuple(int(v) for v in p) for p in emu.pal_master()],
            "oam": list(emu.oam()),
        }


def make_coin_frames(st, card_pal=None):
    """4 subimages of 8x8 RGBA:
    0, 1, 2: title coin shimmer colors 0x27, 0x17, 0x07 (title backdrop pixels transparent,
             includes exact NES rim pixels from sprite #0 behind BG + tile c=3 outline).
    3:       intro-card coin icon (static 0x27 body, transparent elsewhere over black).
    """
    bg_chr = st["bg_chr"]
    c_tile = tile_c(bg_chr, 0x2E)
    pm = st["pm"]
    # Compute exact non-shimmer opaque pixels from OAM #0 + BG tile c=3 on title (verified vs XBuf).
    # OAM #0: tile 0xFF, attr 0x23, oam_y=24, x=88 -> screen top-left (88, 25), SPR palette 3.
    oam = st["oam"]
    oy0, tid0, attr0, ox0 = oam[0], oam[1], oam[2], oam[3]
    assert (oy0, tid0, attr0, ox0) == (24, 0xFF, 0x23, 88), (oy0, tid0, attr0, ox0)
    s0 = tile_c(st["spr_chr"], tid0)
    sp3_base = 16 + (attr0 & 3) * 4  # SPR palette 3
    black = tuple(pm[0x0F]) + (255,)
    # Non-shimmer tile colors: c=3 uses BG pal 3 c3 on title = pal[15] = 0x0F (black).
    # On title pal[15] == 0x0F, and sprite #0 shows through BG c==0 (except where sprite x>=8 etc).
    static_px = {}  # (px,py) -> RGBA for title static opaque pixels
    for py in range(8):
        for x_off in range(8):
            sx, sy = x_off + 88, py + 24  # screen coords inside box (88..95, 24..31)
            c_bg = c_tile[py][x_off]
            if c_bg == 1:
                continue  # shimmer pixel (c1)
            if c_bg != 0:
                # c_bg == 3 -> BG pal 3 color 3
                pg = attr_pal(st["nt"], 11, 3)
                static_px[(x_off, py)] = tuple(pm[st["pal"][pg * 4 + c_bg]]) + (255,)
            else:
                # BG transparent -> sprite #0 may show (sprite screen pixel sx, sy -> local sx-ox0, sy-(oy0+1))
                lx, ly = sx - ox0, sy - (oy0 + 1)
                if 0 <= lx < 8 and 0 <= ly < 8:
                    sc = s0[ly][lx]
                    if sc != 0:
                        static_px[(x_off, py)] = tuple(pm[st["pal"][sp3_base + sc]]) + (255,)

    shimmer_nes = [0x27, 0x17, 0x07]
    frames = []
    for nes_col in shimmer_nes:
        im = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
        px = im.load()
        for py in range(8):
            for x_off in range(8):
                if c_tile[py][x_off] == 1:
                    px[x_off, py] = tuple(pm[nes_col]) + (255,)
                elif (x_off, py) in static_px:
                    px[x_off, py] = static_px[(x_off, py)]
        frames.append(im)

    # Subimage 3: intro card static coin (verified static across k=10..145).
    # On card, coin box draws BG tile 0x2E in BG palette 3 with pal_c[13]=0x27 and pal_c[15]=0x1C
    # (c=3 rim pixels render as FCEUX master palette 0x1C); c==0 pixels transparent over black card fill.
    if card_pal is None:
        card_pal = fetch_card_state(k=40)["pal"]
    card = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    cpx = card.load()
    card_c1 = tuple(pm[card_pal[13]]) + (255,)   # 0x27 -> (255,154,56)
    card_c3 = tuple(pm[card_pal[15]]) + (255,)   # 0x1C -> (0,130,138) in FCEUX master palette
    for py in range(8):
        for x_off in range(8):
            if c_tile[py][x_off] == 1:
                cpx[x_off, py] = card_c1
            elif c_tile[py][x_off] == 3:
                cpx[x_off, py] = card_c3
    frames.append(card)
    return frames


def paste_rgba(dst_im, src_rgba, x0, y0):
    """Composite RGBA src onto RGB/RGBA dst at (x0, y0) using src alpha (standard alpha-over)."""
    dst_im.paste(src_rgba, (x0, y0), src_rgba)


def font_strip_rows(ch):
    """8x8 0/1 matrix for spr_smb_font frame corresponding to glyph ch."""
    if ch == "MULT":
        return tf.tile_rows_from_chr(tf.load_chr_bytes(), 0x29, pattern_table=1)  # c values
    return tf.get_bitmap(ch)  # 8x8 of 0/1 already


def font_cell_c1(ch):
    """Uncropped 8x8 matrix of 0/1 (1 = draw white) for spr_smb_font frame."""
    if ch == "MULT":
        rows = tile_c(tf.load_chr_bytes()[0x1000:0x2000], 0x29)
        return [[1 if rows[y][x] == 1 else 0 for x in range(8)] for y in range(8)]
    return tf.get_bitmap(ch)


def draw_smb_string(im, text, x, y, color=(255, 255, 255)):
    """Draw text using spr_smb_font cell placement (monospace 8px advance, 8x8 cells).
    Matches GML scr_smb_text: skips spaces (advances 8), draws frames 0..62 via charset,
    and '*' draws frame 63 (the multiplication cross glyph).
    """
    px = im.load()
    for i, ch in enumerate(text):
        if ch == " ":
            continue
        if ch == "*":
            m = font_cell_c1("MULT")
        else:
            m = font_cell_c1(ch)
        xx0 = x + i * 8
        for py in range(8):
            for x_off in range(8):
                if m[py][x_off]:
                    px[xx0 + x_off, y + py] = color


def layout_overlay_image(s, color_rgb, shadow=False, gap=1, space_advance=5, pad=2):
    """Render proportional layout_text(s) into a tight RGBA sprite image.
    Returns (pil_rgba, draw_offset_x, draw_offset_y) such that drawing at (x0 - draw_offset_x,
    y_top - draw_offset_y) places layout origin at (x0, y_top). Simpler: pass explicit origin below."""
    items, _total_w = tf.layout_text(s, gap=gap, space_advance=space_advance)
    # Lit pixels are at layout-origin-relative (pen + dx, my0 + dy) for 0 <= dx < w, 0 <= dy < h,
    # sampling the tight ink box m[my0 + dy][mx0 + dx].
    pts_face = []
    for (pen, mx0, my0, w, h, m) in items:
        for dy in range(h):
            for dx in range(w):
                if m[my0 + dy][mx0 + dx]:
                    pts_face.append((pen + dx, my0 + dy))
    if not pts_face:
        return Image.new("RGBA", (1, 1), (0, 0, 0, 0)), 0, 0
    pts_all = list(pts_face)
    if shadow:
        pts_all = pts_all + [(x + 1, y + 1) for (x, y) in pts_face]
    xmin_a = min(p[0] for p in pts_all)
    ymin_a = min(p[1] for p in pts_all)
    xmax_a = max(p[0] for p in pts_all)
    ymax_a = max(p[1] for p in pts_all)
    w_img = xmax_a - xmin_a + 1
    h_img = ymax_a - ymin_a + 1
    im = Image.new("RGBA", (w_img, h_img), (0, 0, 0, 0))
    px = im.load()
    black = (0, 0, 0, 255)
    face_c = tuple(color_rgb) + (255,)
    if shadow:
        for (lx, ly) in pts_face:
            px[lx + 1 - xmin_a, ly + 1 - ymin_a] = black
    for (lx, ly) in pts_face:
        px[lx - xmin_a, ly - ymin_a] = face_c
    # Return image plus offsets to subtract from desired origin (x_origin, y_top) so that
    # drawing at (draw_x, draw_y) == (x_origin - left_off, y_top - top_off) puts layout origin there.
    # Here xmin_a is the leftmost drawn pixel's offset from x_origin (>=0), ymin_a is offset from y_top.
    return im, xmin_a, ymin_a


def make_credit_sprite(text=CREDIT_TEXT):
    """Credit in white (255,255,255) (same as NES 0x30). Origin layout (x=13, y_top=123).
    Return (im, draw_x, draw_y) with draw_x = x_origin - xmin_a (keeps pixels aligned to integers)."""
    im, xmin_a, ymin_a = layout_overlay_image(text, (255, 255, 255), shadow=False)
    return im, 13 - xmin_a, 123 - ymin_a
