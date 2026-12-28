# Headless FCEUX + ROM asset tools

Generic extract-everything toolkit for any NES ROM: CHR tilesets, sprite
sheets, PRG strings/entropy, runtime PPU dumps, screenshots, audio mixes,
per-channel stems and APU write logs. Linux, Python 3.11+, gcc/make/git.
No display, sound card, SDL or Lua needed.

The "headless FCEUX" is the **FCEUmm libretro core** (the FCEUX-family
emulator) driven straight from Python through `ctypes`. A small patch
(`fceumm_debug.patch`, cf. the Mesen patch in `../capture/`) adds
read-only inspection buffers; it never changes emulation.

This complements `tools/capture/` (deep, game-specific Mesen work): use
this directory for quick generic extraction from any ROM, and Mesen for
cycle-level reverse engineering.

## Setup

```bash
cd tools/fceux
pip install -r requirements.txt     # numpy, pillow
./install.sh                        # clone + patch + build core into work/
```

`install.sh` pins the tested upstream commit, applies the patch and drops
`work/fceumm_libretro.so` next to it. Set `FCEUX_CORE=/path/to/core.so`
to use a core built elsewhere. `work/` is git-ignored.

## Quickstart

```bash
cd tools/fceux
ROM="../../Chip 'n Dale - Rescue Rangers 2 (USA).nes"

# everything at once: static + 600-frame runtime dump + audio + report.md
python3 extract_all.py --rom "$ROM" --out out/chipndale2

# static only (no core needed): tilesets, sprites, PRG scan
python3 extract_all.py --rom "$ROM" --out out/static --static-only
```

Outputs under `out/<game>/`: `rom.json`, `tilesets/`, `sprites/`,
`prg/`, `runtime/`, `sprites_used/`, `audio/`, `report.md`.

## The tools

| Tool | Needs core | What it does |
|---|---|---|
| `nes_rom.py` | no | iNES/NES 2.0 info: mapper, banks, vectors, hashes |
| `extract_tilesets.py` | no | every CHR bank -> PNG grid + `tilesets.json` (hashes, dedup) + contact sheet |
| `extract_sprites.py` | no / yes | static 8x8 + 8x16 sheets (index 0 transparent); with `--from-dump`, the sprites the game really shows, in real colors |
| `scan_prg.py` | no | text strings, per-256B entropy map, high-entropy runs, vectors |
| `dump_runtime.py` | yes | scripted run -> screenshots, per-frame CHR/NT/PAL/OAM/RAM, audio WAV, APU log |
| `extract_audio.py` | yes | mix WAV, `--stems` (5x APU channels), `--apu-log`, `--retime-60` |
| `extract_all.py` | optional | runs the above in one go + `report.md` |
| `fceux_headless.py` | yes | the `ctypes` frontend (`Fceux` class) everything is built on |

CHR-RAM games have no static tiles; static tools say so and the runtime
dumps cover them instead (`runtime/ppu/*.npz` holds the uploaded tiles).

## Inputs

Schedules count frames from 0 at power-on, ranges inclusive:

```
"60-61:START, 120:A, 200-260:B+RIGHT"
```

Buttons: `A B SELECT START UP DOWN LEFT RIGHT`. `--inputs` is player 1,
`--inputs2` player 2. Runs are deterministic for a fixed core build, ROM
and schedule, so stems line up sample-for-sample with the mix.

## Core options

`Fceux(rom, options={...})` overrides any `fceumm_*` option at boot
(defaults: full 256x240, raw pixels, default palette, 48 kHz, very-high
sound quality). `dump_runtime.py` / `extract_audio.py` take `--option
KEY=VALUE`. Useful ones: `fceumm_apu_1..5=disabled` (channel mutes for
stems - `extract_audio.py --stems` does this for you),
`fceumm_region=NTSC|PAL|Dendy`, `fceumm_palette`.

## Debug buffers (the patch)

Exposed as `retro_get_memory_data` ids; `Fceux.debug_*()` wraps them:

| id | size | contents |
|---|---|---|
| 100 | 8 KiB | pattern tables $0000-$1FFF as currently mapped (bank switches included) |
| 101 | 4 KiB | logical nametables 0-3 (mirroring resolved) |
| 102 | 32 B | palette RAM |
| 103 | 256 B | OAM |
| 104 | 16 B | PPU0-3, XOffset, TempAddr, RefreshAddr, scanline |
| 105 | 2+2x2048 B | APU log: u16LE count + (reg, value) pairs, reg = addr-$4000 |
| 106 | - | reading clears the APU log (returns NULL) |

The log covers $4000-$4017 incl. OAM DMA ($4014); it saturates at 2048
writes between clears (the tools clear it every frame).

## Notes

- One `Fceux` per process (core global state); parallelize with processes.
- Audio is 48 kHz stereo; the NES runs at 60.099 fps, so a raw recording
  drifts ~0.17% against a 60.000 fps clock - `--retime-60` fixes that for
  GMS-style consumers (800 samples/frame, linear resample).
- Screenshots use the core's default palette, the same 64 RGB triples in
  `nes_palette.py` used to colorize runtime sprites.
