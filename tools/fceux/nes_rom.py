#!/usr/bin/env python3
"""Parse an NES ROM (iNES / NES 2.0) and describe its PRG/CHR banks.

Used by the other tools; also runs standalone as a ROM-info reporter:

    python3 nes_rom.py --rom game.nes
    python3 nes_rom.py --rom game.nes --json out/rom.json
"""
import argparse
import hashlib
import json
import os
import struct
import zlib

MAPPER_NAMES = {
    0: "NROM", 1: "MMC1", 2: "UxROM", 3: "CNROM", 4: "MMC3", 5: "MMC5",
    7: "AxROM", 9: "MMC2", 10: "MMC4", 11: "ColorDreams", 66: "GxROM",
    71: "Camerica", 34: "BNROM/NINA-001",
}


def parse_rom(path):
    """Return a dict describing the ROM. Raises ValueError on bad files."""
    raw = open(path, "rb").read()
    if len(raw) < 16 or raw[:4] != b"NES\x1a":
        raise ValueError("not an iNES ROM (missing NES\\x1a header): %s" % path)
    prg16 = raw[4]  # 16 KiB units
    chr8 = raw[5]   # 8 KiB units
    f6, f7, f8, f9 = raw[6], raw[7], raw[8], raw[9]
    nes2 = (f7 & 0x0C) == 0x08

    if nes2:
        mapper = ((f7 & 0xF0) | (f6 >> 4)) | ((f8 & 0x0F) << 8)
        submapper = (f8 & 0xF0) >> 4
        prg_bytes = (((f9 & 0x0F) << 8) | prg16) * 16 * 1024 if prg16 or f9 & 0x0F else 0
        chr_bytes = (((f9 & 0xF0) << 4) | chr8) * 8 * 1024 if chr8 or f9 & 0xF0 else 0
        # NOTE: NES 2.0 exponent/multiplier size encoding is not handled;
        # no licensed game uses it.
    else:
        mapper = (f7 & 0xF0) | (f6 >> 4)
        submapper = 0
        prg_bytes = (prg16 if prg16 else 256) * 16 * 1024
        chr_bytes = chr8 * 8 * 1024

    trainer = bool(f6 & 0x04)
    battery = bool(f6 & 0x02)
    four_screen = bool(f6 & 0x08)
    if four_screen:
        mirroring = "four-screen"
    elif f6 & 0x01:
        mirroring = "vertical"
    else:
        mirroring = "horizontal"
    # NOTE: for mapper-controlled mirroring (MMC1/MMC3/...) the header bit is
    # only a power-on hint; the game re-programs it at boot.

    off = 16 + (512 if trainer else 0)
    if len(raw) < off + prg_bytes + chr_bytes:
        raise ValueError("ROM truncated: header claims %d PRG + %d CHR bytes, "
                         "file has %d" % (prg_bytes, chr_bytes, len(raw) - off))
    prg = raw[off:off + prg_bytes]
    chr_rom = raw[off + prg_bytes:off + prg_bytes + chr_bytes]
    trailing = len(raw) - (off + prg_bytes + chr_bytes)

    vectors = {}
    if len(prg) >= 6:
        tail = prg[-6:]
        vectors = {"nmi": struct.unpack("<H", tail[0:2])[0],
                   "reset": struct.unpack("<H", tail[2:4])[0],
                   "irq": struct.unpack("<H", tail[4:6])[0]}

    def bank_hashes(data, bank):
        return [{"index": i, "offset": i * bank, "size": bank,
                 "sha1": hashlib.sha1(data[i * bank:(i + 1) * bank]).hexdigest(),
                 "crc32": "%08X" % (zlib.crc32(data[i * bank:(i + 1) * bank]) & 0xFFFFFFFF)}
                for i in range(len(data) // bank)] if data else []

    return {
        "file": os.path.basename(path),
        "size": len(raw),
        "format": "NES 2.0" if nes2 else "iNES",
        "mapper": mapper,
        "mapper_name": MAPPER_NAMES.get(mapper, "mapper %d" % mapper),
        "submapper": submapper,
        "mirroring_header": mirroring,
        "battery": battery,
        "trainer": trainer,
        "prg_bytes": len(prg),
        "prg_banks_16k": len(prg) // 16384,
        "chr_bytes": len(chr_rom),
        "chr_banks_8k": len(chr_rom) // 8192,
        "chr_banks_4k": len(chr_rom) // 4096,
        "chr_ram": len(chr_rom) == 0,
        "trailing_bytes": trailing,
        "vectors": vectors,
        "md5": hashlib.md5(raw).hexdigest(),
        "sha1": hashlib.sha1(raw).hexdigest(),
        "prg_sha1": hashlib.sha1(prg).hexdigest(),
        "prg_crc32": "%08X" % (zlib.crc32(prg) & 0xFFFFFFFF),
        "chr_sha1": hashlib.sha1(chr_rom).hexdigest() if chr_rom else None,
        "chr_crc32": "%08X" % (zlib.crc32(chr_rom) & 0xFFFFFFFF) if chr_rom else None,
        "prg_bank_hashes": bank_hashes(prg, 16384),
        "chr_bank_hashes": bank_hashes(chr_rom, 4096),
        "_prg": prg,
        "_chr": chr_rom,
    }


def load_chr(path, bank_size=4096):
    """Return (info, [banks]) with CHR split into bank_size chunks."""
    info = parse_rom(path)
    if info["chr_ram"]:
        raise ValueError("ROM uses CHR-RAM (no static tiles); use dump_runtime.py instead")
    data = info["_chr"]
    return info, [data[i:i + bank_size] for i in range(0, len(data), bank_size)]


def main():
    ap = argparse.ArgumentParser(description="Describe an NES ROM.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--json", default=None, help="write full report (incl. bank hashes) here")
    a = ap.parse_args()
    info = parse_rom(a.rom)
    print("file:      %s (%d bytes)" % (info["file"], info["size"]))
    print("format:    %s   mapper %d (%s)%s" % (
        info["format"], info["mapper"], info["mapper_name"],
        (" submapper %d" % info["submapper"]) if info["format"] == "NES 2.0" else ""))
    print("prg:       %d bytes (%d x 16K)" % (info["prg_bytes"], info["prg_banks_16k"]))
    if info["chr_ram"]:
        print("chr:       CHR-RAM (tiles are uploaded by the game at run time)")
    else:
        print("chr:       %d bytes (%d x 8K / %d x 4K)" % (
            info["chr_bytes"], info["chr_banks_8k"], info["chr_banks_4k"]))
    print("mirror:    %s (header hint; mappers can re-program it)" % info["mirroring_header"])
    print("battery:   %s   trainer: %s" % (info["battery"], info["trainer"]))
    v = info["vectors"]
    print("vectors:   NMI=$%04X RESET=$%04X IRQ=$%04X" % (v["nmi"], v["reset"], v["irq"]))
    print("md5:       %s" % info["md5"])
    print("prg crc32: %s   chr crc32: %s" % (info["prg_crc32"], info["chr_crc32"]))
    if info["trailing_bytes"]:
        print("warning:   %d trailing bytes after PRG+CHR" % info["trailing_bytes"])
    if a.json:
        out = {k: v for k, v in info.items() if not k.startswith("_")}
        json.dump(out, open(a.json, "w"), indent=1)
        print("wrote %s" % a.json)


if __name__ == "__main__":
    main()
