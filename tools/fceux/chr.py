"""NES CHR (tile) decoding and PNG rendering helpers. Requires numpy + PIL."""
import hashlib

import numpy as np
from PIL import Image

from nes_palette import GRAY4


def decode_chr(data):
    """Decode CHR bytes -> (ntiles, 8, 8) uint8 array of 2bpp pixels (0-3).

    Each tile is 16 bytes: bitplane 0 (rows 0-7) then bitplane 1 (rows 0-7).
    """
    data = np.frombuffer(bytes(data), dtype=np.uint8)
    if len(data) % 16:
        raise ValueError("CHR size %d is not a multiple of 16" % len(data))
    tiles = data.reshape(-1, 16)
    lo = np.unpackbits(tiles[:, :8], axis=1).reshape(-1, 8, 8)
    hi = np.unpackbits(tiles[:, 8:], axis=1).reshape(-1, 8, 8)
    return (lo | (hi << 1)).astype(np.uint8)


def tile_hashes(tiles):
    """sha1 (first 12 hex chars) per tile; used for dedup/identity."""
    return [hashlib.sha1(t.tobytes()).hexdigest()[:12] for t in tiles]


def render_tiles(tiles, subpal=GRAY4, scale=2, cols=16, transparent=False,
                 grid=False, background=(0, 0, 0)):
    """Render tiles (n,8,8) to a PIL image.

    subpal: 4 RGB triples for pixel values 0-3. If transparent, value 0
    becomes alpha 0 (RGBA output); otherwise RGB on `background`.
    """
    n = len(tiles)
    rows = max(1, (n + cols - 1) // cols)
    w, h = cols * 8 * scale, rows * 8 * scale
    pal = np.array(subpal, dtype=np.uint8)
    img = np.zeros((rows * 8, cols * 8, 3), dtype=np.uint8)
    img[:, :] = background
    alpha = None
    if transparent:
        alpha = np.zeros((rows * 8, cols * 8), dtype=np.uint8)
    for i, t in enumerate(tiles):
        y, x = divmod(i, cols)
        img[y * 8:(y + 1) * 8, x * 8:(x + 1) * 8] = pal[t]
        if transparent:
            alpha[y * 8:(y + 1) * 8, x * 8:(x + 1) * 8] = (t != 0) * 255
    if transparent:
        out = np.dstack([img, alpha])
        mode = "RGBA"
    else:
        out = img
        mode = "RGB"
    im = Image.fromarray(out, mode)
    if scale != 1:
        im = im.resize((w, h), Image.NEAREST)
    if grid and scale >= 2:
        from PIL import ImageDraw
        d = ImageDraw.Draw(im)
        for i in range(1, cols):
            d.line([(i * 8 * scale, 0), (i * 8 * scale, h)], fill=(60, 60, 60))
        for j in range(1, rows):
            d.line([(0, j * 8 * scale), (w, j * 8 * scale)], fill=(60, 60, 60))
    return im


def render_nametable(nt, chr_tables, pal_ram, nes_palette, sprites_8x16=False):
    """Render one 1 KiB nametable (plus its attribute table) to 256x240 RGB.

    nt: 1024 bytes (960 tile indices + 64 attribute bytes).
    chr_tables: (ntiles,8,8) pattern table the background uses ($0000 bank).
    pal_ram: 32 bytes of NES palette RAM ($3F00-$3F1F); entries 0-15 used.
    nes_palette: 64 RGB triples.
    """
    nt = bytes(nt)
    idx = np.frombuffer(nt[:960], dtype=np.uint8).reshape(30, 32).astype(int)
    attr = np.frombuffer(nt[960:1024], dtype=np.uint8)
    pal = np.array(nes_palette, dtype=np.uint8)
    sub = np.array(pal_ram[:16], dtype=np.uint8)
    img = np.zeros((240, 256, 3), dtype=np.uint8)
    for ty in range(30):
        for tx in range(32):
            a = attr[(ty // 4) * 8 + (tx // 4)]
            shift = ((ty // 2) & 1) * 4 + ((tx // 2) & 1) * 2
            sp = (a >> shift) & 3
            base = sp * 4
            tile = chr_tables[idx[ty, tx] % len(chr_tables)]
            colors = sub[[0, base + 1, base + 2, base + 3]]
            img[ty * 8:(ty + 1) * 8, tx * 8:(tx + 1) * 8] = pal[colors[tile]]
    return Image.fromarray(img, "RGB")


def describe_bank(tiles):
    """Stats for one bank: unique/blank/duplicate tile counts + hashes."""
    n = len(tiles)
    h = tile_hashes(tiles)
    blank = int(sum(1 for t in tiles if not t.any()))
    return {"tiles": n, "unique": len(set(h)), "blank": blank,
            "sha1": hashlib.sha1(np.asarray(tiles).tobytes()).hexdigest()[:16]}
