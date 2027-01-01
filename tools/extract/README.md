# FCEUX extraction tools

These scripts are the reproducible source of the assets in `assets/`.
Use **FCEUX** (never JSNES — its red/blue channels are swapped).

## Files

- `capture_title.lua` — FCEUX Lua script; detects the title screen by pixel
  signature and dumps `title_raw.ppm` (256×240, 24-bit).
- `process_title.py` — Pillow script; removes the ULTRA Games logo and
  "© KONAMI 1990", splits the remaining art into GMS 1.4 sprites with
  transparent black, writes the palette reference.
- `capture_cursor_sfx.lua` — FCEUX Lua script; waits for the title screen,
  presses SELECT twice (cursor movement) then START once (confirm), and records
  the APU to `title_sfx_raw.wav`, logging each `emu.framecount()` to
  `title_sfx.log`.
- `extract_cursor_sfx.py` — crops both sounds from `title_sfx_raw.wav` into
  `snd_menu_move.wav` (SELECT, 0.437 s) and `snd_menu_confirm.wav` (START,
  0.900 s), 44100 Hz mono 16-bit PCM, with no gain change.
- `build_fceux.sh` — builds the headless FCEUX 2.2.3 SDL2/Lua extractor used
  here (with `--soundrecord` finalisation via a Lua `emu.quit()` helper).
- `capture_char_select.lua` — FCEUX Lua script; dumps ten matched badge-on/off
  PPM captures for the four 1P positions and the 2P badge.
- `process_char_select.py` — Pillow/NumPy script; splits the captures into GMS
  1.4 sprites (header, frame, colored/gray portraits, 1P/2P badges). Badge
  pixels are limited to the NES sprite mask; opaque black badge interiors are
  preserved and everything outside is transparent.
- `capture_char_select_audio.lua` — FCEUX Lua script; records baseline /
  D-pad / A-press WAVs (edit `MODE`, run three times).
- `extract_char_select_audio.py` — crops the BGM segment and isolates the
  move/confirm SFX by subtracting the baseline WAV.
- `capture_stage1.lua` — captures 1001 consecutive frames from the final
  character-select A press through the Scene 1 intro and into gameplay.
- `process_stage1.py` — turns those frames into four 64-frame city sheets,
  four 64-frame rooftop sheets, and the three-shade 8×8 glyph atlas.
- `capture_stage1_audio.lua` — records matched intro and no-A baseline WAVs
  with frame landmarks for the Scene 1 audio mix.
- `process_stage1_audio.py` — removes the old music tail and gameplay audio,
  and writes the frame-aligned `snd_stage1_intro.wav`.
- `process_stage1_gameplay.py` — extracts only the first 256×240 gameplay
  screen from an instrumented canonical capture into three background/fire
  plates and two transparent Leonardo atlases. Raw captures stay outside Git.
- The directional soldier atlases use a separate object-7 trace/alignment
  probe. Their source frames, part ownership, anchors, and validation totals
  are recorded in `assets/graphics/stage1_gameplay/enemy_manifest.json`; the
  temporary probe and raw captures are not committed. See
  `docs/STAGE1_ENEMY.md`.
- The separate left-facing hold/hit state sheet uses an object-0 bank-guarded
  writer/alignment probe. Its source frames, part records, anchor, and
  validation totals are recorded in
  `assets/graphics/stage1_gameplay/player_states_manifest.json`; the temporary
  probe and raw captures are not committed.

## Reproducing the title capture

```bash
fceux --sound 0 --loadlua capture_title.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
python3 process_title.py title_raw.ppm ../../assets/graphics/title
```

## Reproducing the title SFX capture

```bash
fceux --sound 1 --soundrate 44100 --soundq 2 \
      --soundrecord title_sfx_raw.wav \
      --loadlua capture_cursor_sfx.lua \
      "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
python3 extract_cursor_sfx.py title_sfx_raw.wav ../../assets/audio/title
```

## Reproducing the character-select capture

```bash
mkdir -p /home/user/tools/work
fceux --sound 0 --loadlua capture_char_select.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
# The script writes badge1_*_on/off.ppm and badge2_on/off.ppm there.
python3 process_char_select.py /home/user/tools/work \
  ../../assets/graphics/char_select
```

## Reproducing the character-select audio

```bash
# Edit MODE in capture_char_select_audio.lua (0, then 1, then 2),
# recording cs_base.wav / cs_move.wav / cs_confirm.wav each time:
fceux --sound 1 --soundrate 44100 --soundq 2 --soundrecord cs_base.wav \
      --loadlua capture_char_select_audio.lua "<ROM>"
python3 extract_char_select_audio.py <workdir> ../../assets/audio/char_select
```

## Reproducing the Scene 1 intro

Run from `tools/extract/` so the relative ROM and output paths below resolve
correctly. The example capture destination is absolute and stays outside the
Git working tree.

```bash
STAGE1_CAPTURE_DIR=/tmp/stage1_capture fceux --sound 0 \
  --loadlua capture_stage1.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
python3 process_stage1.py /tmp/stage1_capture ../../assets/graphics/stage_intro
```

The processor uses the `A_PRESS` landmark in `frames.log`, so it does not
depend on a particular boot-frame number. It writes:

- `spr_stage1_city_0.png` … `_3.png`: 247 city frames, 64 frames per sheet.
- `spr_stage1_rooftop_0.png` … `_3.png`: 252 rooftop frames, 64 per sheet.
- `spr_stage1_font.png`: 18 glyphs in an 8×8 grid, with dark-gray,
  light-gray, and white rows.
- `palette_stage1.txt`: the exact FCEUX colors used by the intro.

Each cutscene sheet is an 8×8 grid of 256×240 cells (2048×1920 pixels).
Import it as one image with origin `(0,0)`; the Draw event uses
`draw_sprite_part` with row-major source-cell offsets. The font atlas is a
single 144×24 sprite and is sampled with `draw_sprite_part`, not sliced into
sub-images.

### Reproducing the Scene 1 audio

Run from `tools/extract/`. These two passes use the same navigation and frame
landmarks; the baseline pass omits the final A press so the processor can
verify alignment and remove the old character-select tail.

```bash
mkdir -p /tmp/stage1_audio
STAGE1_AUDIO_LOG=/tmp/stage1_audio/intro.log fceux --sound 1 \
  --soundrate 44100 --soundq 2 \
  --soundrecord /tmp/stage1_audio/intro_raw.wav \
  --loadlua capture_stage1_audio.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
STAGE1_AUDIO_MODE=baseline STAGE1_AUDIO_LOG=/tmp/stage1_audio/baseline.log \
  fceux --sound 1 --soundrate 44100 --soundq 2 \
  --soundrecord /tmp/stage1_audio/baseline_raw.wav \
  --loadlua capture_stage1_audio.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
python3 process_stage1_audio.py /tmp/stage1_audio \
  ../../assets/audio/stage_intro
```

The processor expects `intro_raw.wav`, `intro.log`, `baseline_raw.wav`, and
`baseline.log` in the capture directory. It writes a 44100 Hz mono 16-bit
`snd_stage1_intro.wav` aligned to intro frame 0. The output preserves the
intro music/SFX, removes the old music prefix, and excludes gameplay audio.
Raw WAVs and logs stay outside the Git working tree.

### Reproducing the first gameplay screen

The first-screen processor uses the instrumented canonical capture's
`state.log`, numbered `*_screen.ppm`, and `*_render.bin` files. It does not
need the intro captures:

```bash
python3 process_stage1_gameplay.py /tmp/scene1_canonical \
  ../../assets/graphics/stage1_gameplay
```

The output directory must already contain `palette_nes.txt` (the committed
palette reference). The processor writes three 256×240 background plates,
right/left 880×80 Leonardo atlases, and `manifest.json`. It rejects missing or
mismatched sprite pixels and background plates whose HUD/room differs from the
first-screen reference. The capture itself requires the temporary render-probe
instrumentation; raw captures are not committed.

The separate 768×80 special/kick atlases come from the filtered special and
jump-kick probes. Their six source frames and measured offsets are recorded in
`moves_manifest.json`; they are not additional cells produced by the canonical
eleven-frame processor.

Notes:

- If your FCEUX build does not have the `emu.quit()` helper, replace the last
  line of the Lua scripts with `os.exit()` (but note that stock FCEUX may not
  finalise the `--soundrecord` WAV header on abrupt exit; let it run a few
  extra frames or use the headless build from `build_fceux.sh`).
- A stock FCEUX GUI can also run these Lua scripts via
  `Tools → Lua → Load Lua Script...` after starting the ROM; outputs are written
  to FCEUX's working folder.
- Detection is signature-based (blue ULTRA speed line + red ARCADE GAME +
  green turtle cursor), so it does not depend on a frame counter.
