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
python3 tools/fceux/smoke_test.py "Hudson's Adventure Island (USA).nes"
```

The test runs 180 frames with no controller input and checks for both video
and audio output. It uses a temporary directory for emulator data and does not
extract or save assets. Pass `--frames N` to change the length. The ROM is not
redistributed by the scripts.

## Title-screen extraction and checks

The installer builds the core with XRGB8888 output. With Pillow installed,
regenerate the title assets and check the timing model with:

```sh
python3 tools/fceux/extract_title.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_title.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_title_fan.py "Hudson's Adventure Island (USA).nes"
```

The first command overwrites `assets/title/`, including the original reference
art in `assets/title/original/`. The default fan title says REIMAGINED and
A FAN PROJECT BY KIWITASTICSTREAMER; see `gml/title/README.md` for custom wording and import
instructions. The first verifier checks the original timing model against
FCEUX; the second checks the fan edits. Neither executes GameMaker code.

## AREA/ROUND intro extraction and checks

With the same core and Pillow:

```sh
python3 tools/fceux/extract_area_intro.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_area_intro.py "Hudson's Adventure Island (USA).nes"
```

The extractor overwrites `assets/area_intro/`. See `gml/area_intro/README.md`
for import and title-handoff instructions. The verifier compares a Python
model, not actual GML execution.

## Opening gameplay extraction and checks

With the same core and Pillow:

```sh
python3 tools/fceux/extract_gameplay_opening.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_gameplay_opening.py "Hudson's Adventure Island (USA).nes"
```

The extractor overwrites `assets/gameplay_opening/`. The verifier compares
initial, idle, stationary jump and walking-pose compositions against FCEUX, not the
actual GML or movement model. For import steps, controls and the deliberately
limited scope, see `gml/gameplay_opening/README.md`.
