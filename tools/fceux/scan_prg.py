#!/usr/bin/env python3
"""Scan a ROM's PRG for generic "other" assets: text strings, bank hashes,
entropy map (compressed/data vs code regions), and interrupt vectors.

    python3 scan_prg.py --rom game.nes --out out/game/prg

Writes strings.txt (offset + text), entropy.csv (per-256-byte-block
Shannon entropy - handy for spotting compressed graphics, DPCM samples
and pointer tables), and prg.json (full report).
"""
import argparse
import hashlib
import json
import math
import os
import zlib
from collections import Counter

from nes_rom import parse_rom


def find_strings(data, minlen=4):
    """Yield (offset, text) for runs of printable ASCII (incl. common shifts)."""
    out = []
    start = None
    cur = []
    for i, b in enumerate(data):
        if 0x20 <= b < 0x7F:
            if start is None:
                start = i
            cur.append(chr(b))
        else:
            if cur and len(cur) >= minlen:
                text = "".join(cur)
                # skip boring runs (padding, tables of spaces)
                if text.strip(" .0").strip():
                    out.append((start, text))
            start = None
            cur = []
    if cur and len(cur) >= minlen and "".join(cur).strip(" .0").strip():
        out.append((start, "".join(cur)))
    return out


def entropy_blocks(data, block=256):
    out = []
    for off in range(0, len(data), block):
        chunk = data[off:off + block]
        n = len(chunk)
        if not n:
            break
        freq = Counter(chunk)
        ent = -sum(c / n * math.log2(c / n) for c in freq.values())
        out.append((off, round(ent, 3)))
    return out


def main():
    ap = argparse.ArgumentParser(description="Scan PRG for strings/entropy.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--minlen", type=int, default=4)
    a = ap.parse_args()
    info = parse_rom(a.rom)
    prg = info["_prg"]
    os.makedirs(a.out, exist_ok=True)

    strings = find_strings(prg, a.minlen)
    with open(os.path.join(a.out, "strings.txt"), "w") as f:
        for off, text in strings:
            f.write("PRG+$%05X  %s\n" % (off, text))

    ent = entropy_blocks(prg)
    with open(os.path.join(a.out, "entropy.csv"), "w") as f:
        f.write("offset,size,entropy_bits\n")
        for off, e in ent:
            f.write("$%05X,256,%s\n" % (off, e))
    # flag high-entropy runs (>=7.0 bits/byte over >=1 KiB): likely compressed
    # graphics, DPCM samples or dense pointer tables.
    runs = []
    start = None
    for off, e in ent:
        if e >= 7.0:
            if start is None:
                start = off
        elif start is not None:
            if off - start >= 1024:
                runs.append((start, off - start))
            start = None
    if start is not None and len(prg) - start >= 1024:
        runs.append((start, len(prg) - start))

    report = {
        "rom": info["file"], "mapper": info["mapper"],
        "prg_bytes": len(prg), "prg_sha1": info["prg_sha1"],
        "prg_crc32": info["prg_crc32"], "vectors": info["vectors"],
        "strings_found": len(strings),
        "high_entropy_runs": [{"offset": "PRG+$%05X" % o, "size": s}
                              for o, s in runs],
        "banks_16k": [{"index": b["index"], "sha1": b["sha1"], "crc32": b["crc32"]}
                      for b in info["prg_bank_hashes"]],
    }
    json.dump(report, open(os.path.join(a.out, "prg.json"), "w"), indent=1)
    print("%d strings, %d high-entropy runs -> %s" % (len(strings), len(runs), a.out))
    v = info["vectors"]
    print("vectors: NMI=$%04X RESET=$%04X IRQ=$%04X" % (v["nmi"], v["reset"], v["irq"]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
