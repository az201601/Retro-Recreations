# Headless FCEUX setup

This setup builds the Libretro port of FCEUX, based on FCEUX 2.7.0, from
[negativeExponent/libretro-fceux](https://github.com/negativeExponent/libretro-fceux)
commit `358c0f9f9f1e3bb55dd8e044c317350bf970093c`. It is a headless core,
not the desktop FCEUX application. It does **not** provide the desktop GUI,
Lua scripting, or the desktop debugger. Further frontend tooling will be
needed for controlled input, capture, and detailed inspection. It is distinct
from FCEUmm. Timing and visual/audio accuracy must be verified as we research;
this smoke test does not establish exact game behavior.

## Install or rebuild

On Linux, with `bash`, `curl`, `tar`, `sha256sum`, `make`, `gcc`, `g++`, and
`ar` available:

```sh
./tools/fceux/install.sh
```

The script downloads the pinned source and zlib 1.3.1, checks their archive
hashes, and builds the core and its compression dependencies. The result is
`tools/emu/fceux/fceux_libretro.so`, which is ignored by Git and may need to
be rebuilt if the sandbox is recreated. No system packages are installed.

## Verify

```sh
python3 tools/fceux/smoke_test.py "Super Mario Bros. (Japan, USA).nes"
```

The test runs 180 frames with no controller input and checks for both video
and audio output. It uses a temporary directory for emulator data and does not
extract or save assets. Pass `--frames N` to change the length. The ROM is not
redistributed by the scripts.

## Title-screen extraction (Super Mario Bros.)

The installer builds the core with XRGB8888 output. With Pillow and numpy
installed, regenerate the exact title assets:

```sh
python3 tools/fceux/smb_title.py                       # capture frame 90 + exact extraction
python3 tools/fceux/make_title_deliverables.py         # copyright strip + starter SMB font
python3 tools/fceux/make_gms_assets.py                # GMS sprite strips + obj_title_create.gml
```

`smb_title.py` captures frame 90 (the resting title) and segments it into the
NES 8×8 grid: **103 unique tiles**, a **30×32 nametable**, and the **12-colour
palette**. The rebuild round-trips the captured frame with **0 pixel
difference** (verified inside the script). Output lands in `assets/title/`;
import instructions are in `gml/title/README.md`.

> The FCEUX Libretro core exposes only the PPU nametable via
> `retro_get_memory_data(2)` and does **not** expose pattern-table / palette
> RAM, and its nametable does not align to the rendered frame under any CHR-bank
> / shift / decode variant. So the nametable + palette are derived directly from
> the frame instead. This is exact by construction.

The legacy Adventure Island scripts (`extract_title.py`, `verify_title.py`) and
`capture.py` / `probe_mem.py` remain in this folder for reference. These checks
do not execute GameMaker code.

