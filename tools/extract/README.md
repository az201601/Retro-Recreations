# FCEUX extraction tools

These scripts are the reproducible source of the assets in `assets/`.
Use **FCEUX** (never JSNES — its red/blue channels are swapped).

## Files

- `capture_title.lua` — FCEUX Lua script; detects the title screen by pixel
  signature and dumps `title_raw.ppm` (256×240, 24-bit).
- `process_title.py` — Pillow script; removes the ULTRA Games logo and
  "© KONAMI 1990", splits the remaining art into GMS 1.4 sprites with
  transparent black, writes the palette reference.

## Reproducing the capture

With FCEUX on PATH (or a built binary):

```bash
fceux --sound 0 --loadlua capture_title.lua \
  "../../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
python3 process_title.py title_raw.ppm ../../assets/graphics/title
```

Notes:

- If your FCEUX build does not have the `emu.quit()` helper, replace the last
  line of `capture_title.lua` with `os.exit()`.
- A stock FCEUX GUI can also run the Lua script via `Tools → Lua → Load Lua Script...`
  after starting the ROM; `title_raw.ppm` is written to FCEUX's working folder.
- Detection is signature-based (blue ULTRA speed line + red ARCADE GAME +
  green turtle cursor), so it does not depend on a frame counter.
