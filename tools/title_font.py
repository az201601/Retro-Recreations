"""Canonical SMB1 8x8 font definitions for the Reimagined title screen.

- Uppercase 'A'-'Z' (and digits '0'-'9') are taken 1:1 from the original SMB ROM CHR
  (pattern table $1000 on title screen, tile IDs 0x0A..0x23 for A..Z, 0x00..0x09 for 0..9).
  Original glyphs draw only color-index 1 ('c==1'), on an 8x8 cell with y=0..6 strokes
  and row y=7 empty (baseline y=6).
- Lowercase 'a'..'z' are custom-drawn 8x8 glyphs designed to match that same chunky NES
  stroke weight, with baseline at row 6, x-height rows 2..6, ascenders from row 0/1,
  and descenders down to row 7.
"""

from pathlib import Path

ROM_PATH = Path(__file__).resolve().parents[1] / "Super Mario Bros. (Japan, USA).nes"
CHR_FILE_OFFSET = 0x10 + 32 * 1024  # 16-byte iNES header + 32KB PRG = 0x8010 (32784)


def load_chr_bytes(rom_path=ROM_PATH):
    data = Path(rom_path).read_bytes()
    prg_banks = data[4]
    chr_off = 16 + prg_banks * 16 * 1024
    return data[chr_off:chr_off + 8192]


def tile_rows_from_chr(chr_bytes, tile_index, pattern_table=1):
    """Return 8x8 matrix of palette indices 0..3 for a BG/SPR CHR tile."""
    base = pattern_table * 0x1000 + tile_index * 16
    out = []
    for y in range(8):
        b0 = chr_bytes[base + y]
        b1 = chr_bytes[base + 8 + y]
        row = []
        for x in range(8):
            shift = 7 - x
            c = ((b0 >> shift) & 1) | (((b1 >> shift) & 1) << 1)
            row.append(c)
        out.append(row)
    return out


def orig_font_bitmap(ch):
    """Extract original uppercase A-Z or digit 0-9 as 8x8 (0/1) matrix from ROM."""
    if "0" <= ch <= "9":
        t = ord(ch) - ord("0")
    elif "A" <= ch <= "Z":
        t = 0x0A + (ord(ch) - ord("A"))
    elif ch == "-":
        t = 0x28
    elif ch == "×":
        t = 0x29
    else:
        raise ValueError(f"No original glyph for {ch!r}")
    m = tile_rows_from_chr(load_chr_bytes(), t, pattern_table=1)
    # Original font uses c==1 (995 pixels c=1, zero c=2/c=3 across 0x00..0x23)
    return [[1 if v == 1 else 0 for v in row] for row in m]


def _G(*rows):
    assert len(rows) == 8, f"Need 8 rows, got {len(rows)}"
    clean = []
    for r in rows:
        assert len(r) == 8, f"Row must be 8 chars, got {len(r)}: {r!r}"
        assert set(r) <= {".", "#"}, f"Bad char in {r!r}"
        clean.append([1 if c == "#" else 0 for c in r])
    return clean


# Lowercase 'a'-'z': baseline row 6 (same as SMB uppercase), x-height rows 2..6,
# ascenders rows 0/1..6, descenders down to row 7.
LOWER_GLYPHS = {
    "a": _G(
        "........",
        "........",
        ".####...",
        "....##..",
        ".#####..",
        "##..##..",
        ".#####..",
        "........",
    ),
    "b": _G(
        "........",
        "##......",
        "##......",
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "........",
    ),
    "c": _G(
        "........",
        "........",
        ".####...",
        "##......",
        "##......",
        "##......",
        ".####...",
        "........",
    ),
    "d": _G(
        "........",
        "....##..",
        "....##..",
        ".#####..",
        "##..##..",
        "##..##..",
        ".#####..",
        "........",
    ),
    "e": _G(
        "........",
        "........",
        ".####...",
        "##..##..",
        "######..",
        "##......",
        ".####...",
        "........",
    ),
    "f": _G(
        "........",
        "..###...",
        ".##.....",
        "#####...",
        ".##.....",
        ".##.....",
        ".##.....",
        "........",
    ),
    "g": _G(
        "........",
        "........",
        ".#####..",
        "##..##..",
        "##..##..",
        ".#####..",
        "....##..",
        ".####...",
    ),
    "h": _G(
        "........",
        "##......",
        "##......",
        "#####...",
        "##..##..",
        "##..##..",
        "##..##..",
        "........",
    ),
    "i": _G(
        "........",
        "........",
        "..##....",
        "........",
        "..##....",
        "..##....",
        "..##....",
        "........",
    ),
    "j": _G(
        "........",
        "....##..",
        "........",
        "....##..",
        "....##..",
        "....##..",
        "##..##..",
        ".####...",
    ),
    "k": _G(
        "........",
        "##......",
        "##......",
        "##..##..",
        "##.##...",
        "#####...",
        "##..##..",
        "........",
    ),
    "l": _G(
        "........",
        ".##.....",
        ".##.....",
        ".##.....",
        ".##.....",
        ".##.....",
        "..##....",
        "........",
    ),
    "m": _G(
        "........",
        "........",
        "####.##.",
        "##.##.##",
        "##.##.##",
        "##.##.##",
        "##.##.##",
        "........",
    ),
    "n": _G(
        "........",
        "........",
        "#####...",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        "........",
    ),
    "o": _G(
        "........",
        "........",
        ".####...",
        "##..##..",
        "##..##..",
        "##..##..",
        ".####...",
        "........",
    ),
    "p": _G(
        "........",
        "........",
        "#####...",
        "##..##..",
        "##..##..",
        "#####...",
        "##......",
        "##......",
    ),
    "q": _G(
        "........",
        "........",
        ".#####..",
        "##..##..",
        "##..##..",
        ".#####..",
        "....##..",
        "....##..",
    ),
    "r": _G(
        "........",
        "........",
        "##.###..",
        "###..##.",
        "##......",
        "##......",
        "##......",
        "........",
    ),
    "s": _G(
        "........",
        "........",
        ".#####..",
        "##......",
        ".####...",
        "....##..",
        "#####...",
        "........",
    ),
    "t": _G(
        "........",
        ".##.....",
        ".##.....",
        "#####...",
        ".##.....",
        ".##.....",
        "..###...",
        "........",
    ),
    "u": _G(
        "........",
        "........",
        "##..##..",
        "##..##..",
        "##..##..",
        "##..##..",
        ".#####..",
        "........",
    ),
    "v": _G(
        "........",
        "........",
        "##..##..",
        "##..##..",
        "##..##..",
        ".####...",
        "..##....",
        "........",
    ),
    "w": _G(
        "........",
        "........",
        "##...##.",
        "##...##.",
        "##.#.##.",
        "#######.",
        ".##.##..",
        "........",
    ),
    "x": _G(
        "........",
        "........",
        "##..##..",
        ".####...",
        "..##....",
        ".####...",
        "##..##..",
        "........",
    ),
    "y": _G(
        "........",
        "........",
        "##..##..",
        "##..##..",
        "##..##..",
        ".#####..",
        "....##..",
        ".####...",
    ),
    "z": _G(
        "........",
        "........",
        "#####...",
        "...##...",
        "..##....",
        ".##.....",
        "#####...",
        "........",
    ),
}

# Proportional layout helpers (all glyphs drawn via their tight ink bounding box so
# leftover transparent columns inside the 8x8 cell never create uneven gaps).
SPACE_ADVANCE = 5
DEFAULT_GAP = 1


def get_bitmap(ch):
    if ch == " ":
        return [[0] * 8 for _ in range(8)]
    if "A" <= ch <= "Z" or "0" <= ch <= "9" or ch in ("-", "×"):
        return orig_font_bitmap(ch)
    if ch in LOWER_GLYPHS:
        return LOWER_GLYPHS[ch]
    raise KeyError(f"Unsupported font character {ch!r}")


def char_ink(ch):
    """Return (min_x, min_y, max_x, max_y, w, h) of lit pixels in ch's 8x8 bitmap."""
    m = get_bitmap(ch)
    xs = [x for y in range(8) for x in range(8) if m[y][x]]
    ys = [y for y in range(8) for x in range(8) if m[y][x]]
    if not xs:
        return (0, 0, -1, -1, 0, 0)
    return (min(xs), min(ys), max(xs), max(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1)


def layout_text(s, gap=DEFAULT_GAP, space_advance=SPACE_ADVANCE):
    """Return (list_of_(pen_offset, min_x, min_y, w, h, bitmap), total_width)."""
    items = []
    pen = 0
    last_end = 0
    for i, ch in enumerate(s):
        if ch == " ":
            pen += space_advance
            continue
        mx0, my0, mx1, my1, w, h = char_ink(ch)
        m = get_bitmap(ch)
        items.append((pen, mx0, my0, w, h, m))
        last_end = pen + w
        pen += w + gap
    return items, last_end


def measure_text(s, gap=DEFAULT_GAP, space_advance=SPACE_ADVANCE):
    return layout_text(s, gap, space_advance)[1]
