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
