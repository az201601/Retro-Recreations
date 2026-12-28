#!/usr/bin/env python3
"""One-shot asset extraction: static + runtime + audio + report.

    python3 extract_all.py --rom game.nes --out out/game
    python3 extract_all.py --rom game.nes --out out/game --frames 1200 \\
        --inputs "60-61:START" --stems --ppu-every 10

Runs, in order: nes_rom.py, extract_tilesets.py, extract_sprites.py
(static), scan_prg.py, dump_runtime.py, extract_sprites.py --from-dump,
extract_audio.py, then writes report.md summarizing everything.

Runtime stages need the headless core (install.sh). Use --static-only to
skip them (pure ROM parsing, no core needed).
"""
import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def run(*args):
    print("+ " + " ".join(args))
    r = subprocess.run([sys.executable] + list(args))
    if r.returncode not in (0, 2):  # 2 = "nothing to extract" (e.g. CHR-RAM)
        raise SystemExit("failed: %s" % " ".join(args))
    return r.returncode


def main():
    ap = argparse.ArgumentParser(description="Extract everything from a ROM.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--frames", type=int, default=600)
    ap.add_argument("--inputs", default="")
    ap.add_argument("--inputs2", default="")
    ap.add_argument("--ppu-every", type=int, default=1)
    ap.add_argument("--stems", action="store_true")
    ap.add_argument("--apu-log", action="store_true")
    ap.add_argument("--retime-60", action="store_true")
    ap.add_argument("--static-only", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)

    run(os.path.join(HERE, "nes_rom.py"), "--rom", a.rom,
        "--json", os.path.join(a.out, "rom.json"))
    run(os.path.join(HERE, "extract_tilesets.py"), "--rom", a.rom,
        "--out", os.path.join(a.out, "tilesets"))
    run(os.path.join(HERE, "extract_sprites.py"), "--rom", a.rom,
        "--out", os.path.join(a.out, "sprites"))
    run(os.path.join(HERE, "scan_prg.py"), "--rom", a.rom,
        "--out", os.path.join(a.out, "prg"))

    if not a.static_only:
        rargs = ["--rom", a.rom, "--frames", str(a.frames),
                 "--inputs", a.inputs, "--inputs2", a.inputs2,
                 "--out", os.path.join(a.out, "runtime"),
                 "--ppu-every", str(a.ppu_every)]
        run(os.path.join(HERE, "dump_runtime.py"), *rargs)
        run(os.path.join(HERE, "extract_sprites.py"), "--from-dump",
            os.path.join(a.out, "runtime"), "--out",
            os.path.join(a.out, "sprites_used"))
        aargs = ["--rom", a.rom, "--frames", str(a.frames),
                 "--inputs", a.inputs, "--inputs2", a.inputs2,
                 "--out", os.path.join(a.out, "audio")]
        if a.stems:
            aargs.append("--stems")
        if a.apu_log:
            aargs.append("--apu-log")
        if a.retime_60:
            aargs.append("--retime-60")
        run(os.path.join(HERE, "extract_audio.py"), *aargs)

    write_report(a)
    print("wrote %s" % a.out)
    return 0


def write_report(a):
    rom = json.load(open(os.path.join(a.out, "rom.json")))
    L = ["# Asset report: %s" % rom["file"], "",
         "Extracted with `tools/fceux` (headless FCEUmm core).", "",
         "## ROM", ""]
    L.append("- format: %s, mapper %d (%s)" %
             (rom["format"], rom["mapper"], rom["mapper_name"]))
    L.append("- PRG: %d bytes (%d x 16K), CRC32 %s" %
             (rom["prg_bytes"], rom["prg_banks_16k"], rom["prg_crc32"]))
    if rom["chr_ram"]:
        L.append("- CHR: CHR-RAM (no static tiles; see runtime/ppu)")
    else:
        L.append("- CHR: %d bytes (%d x 4K banks), CRC32 %s" %
                 (rom["chr_bytes"], rom["chr_banks_4k"], rom["chr_crc32"]))
    v = rom["vectors"]
    L.append("- vectors: NMI=$%04X RESET=$%04X IRQ=$%04X" %
             (v["nmi"], v["reset"], v["irq"]))
    L.append("- MD5: `%s`" % rom["md5"])

    tj = os.path.join(a.out, "tilesets", "tilesets.json")
    if os.path.isfile(tj):
        t = json.load(open(tj))
        L += ["", "## Tilesets (`tilesets/`)", "",
              "- %d banks, %d tiles total, %d unique across banks" %
              (len(t["banks"]), t["tiles_total"], t["tiles_unique_all_banks"]),
              "- `contact_sheet.png`: all banks at a glance",
              "- `tilesets.json`: per-tile hashes for dedup work"]
    sj = os.path.join(a.out, "sprites", "sprites_static.json")
    if os.path.isfile(sj):
        s = json.load(open(sj))
        L += ["", "## Sprite sheets, static (`sprites/`)", "",
              "- %d banks x 8x8 + 8x16, index 0 transparent" %
              len(s["banks"])]
    pj = os.path.join(a.out, "prg", "prg.json")
    if os.path.isfile(pj):
        p = json.load(open(pj))
        L += ["", "## PRG scan (`prg/`)", "",
              "- %d text strings -> `strings.txt`" % p["strings_found"],
              "- %d high-entropy runs (>=1 KiB, likely data/samples)" %
              len(p["high_entropy_runs"])]
        for r in p["high_entropy_runs"][:8]:
            L.append("  - %s, %d bytes" % (r["offset"], r["size"]))
        L.append("- per-256B entropy map -> `entropy.csv`")
    mj = os.path.join(a.out, "runtime", "meta.json")
    if os.path.isfile(mj):
        m = json.load(open(mj))
        L += ["", "## Runtime dump (`runtime/`, %d frames)" % m["frames"], "",
              "- inputs: `%s`" % (m["inputs"] or "(none)"),
              "- `frames.npy`: %s screenshots" %
              ("x".join(map(str, m["frame_shape"])) if m["frame_shape"] else "no"),
              "- `audio.wav`: %d samples @ %g Hz" %
              (m["audio_samples"], m["sample_rate"]),
              "- `ppu/`: %d PPU snapshots (CHR/NT/PAL/OAM/RAM)" %
              len(m["ppu_frames"])]
        uj = os.path.join(a.out, "sprites_used", "sprites_used.json")
        if os.path.isfile(uj):
            u = json.load(open(uj))
            L.append("- `sprites_used/`: %d unique on-screen sprites "
                     "with real palettes" % u["sprites"])
    aj = os.path.join(a.out, "audio", "audio.json")
    if os.path.isfile(aj):
        m = json.load(open(aj))
        L += ["", "## Audio (`audio/`, %d frames)" % m["frames"], ""]
        for f in m["files"]:
            L.append("- `%s`" % f)
    L += ["", "## Regenerating", "",
          "```bash",
          "cd tools/fceux",
          "python3 extract_all.py --rom %s --out %s --frames %d --inputs %s" %
          (a.rom, a.out, a.frames, repr(a.inputs) or '""'),
          "```", ""]
    open(os.path.join(a.out, "report.md"), "w").write("\n".join(L))


if __name__ == "__main__":
    raise SystemExit(main())
