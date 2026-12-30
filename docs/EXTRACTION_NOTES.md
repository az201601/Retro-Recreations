# Extraction notes — TMNT II: The Arcade Game (NES)

## ROM

- File: `Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes`
- MD5: `d39b6d82cd08ccb83f26a66499277ddc`, CRC32: `0xa9217ea2`
- iNES: PRG 256 KiB (16 × 16 KiB), CHR 256 KiB (32 × 8 KiB), Mapper 4 (MMC3),
  horizontal mirroring, NTSC.

## Emulator used for extraction: FCEUX

**JSNES was deliberately not used** because it renders red and blue swapped.
All graphics were read from FCEUX's emulated screen buffer
(`emu.getscreenpixel(x, y, true)`), so the palette is FCEUX's standard NES
palette. Verification pixel: the ULTRA Games "ULTRA" lettering is
`#D82800` (red-orange) with `#24188C` (dark blue) speed lines — correct order.

FCEUX 2.2.3-interim SDL2/Lua source was compiled headless with SDL2 2.30.0
(offscreen/dummy video) purely as a local extraction tool; a small `emu.quit()`
helper was added to finalize `--soundrecord` WAVs and exit cleanly. Stock FCEUX
Lua scripts work with `os.exit()` substituted for `emu.quit()`.

## Boot sequence (60.0988 Hz NTSC frames, deterministic)

| Frames | Screen | Treatment |
|---|---|---|
| 1 – 263 | Copyright / legal text | **Skipped** |
| 264 – 523 | Title screen (with ULTRA Games logo & © KONAMI 1990) | **Extracted, legal text removed** |
| 524 – 574 | Black fade | Skipped |
| 575+ | Attract / demo gameplay, then title again | **Not reproduced** |

Input probing on the title screen showed: `Start` toggles the displayed
1-TURTLE / 2-TURTLES prompt, `A` advances to `SELECT YOUR TURTLE`; no input is
accepted during the copyright screen.

## Title screen pixel map (256 × 240)

| Element | Bounding box (x0,y0)-(x1,y1) | Size | Action |
|---|---|---|---|
| ULTRA Games logo | (80,32)-(183,53) | 104×22 | **Removed** (blanked to black) |
| TMNT II "The Arcade Game" logo | (40,63)-(215,127) | 176×65 | Kept → `spr_title_logo.png` |
| © KONAMI 1990 | (80,144)-(182,151) | 103×8 | **Removed** (blanked to black) |
| Turtle-head cursor | (72,174)-(87,186) | 16×13 | Kept → `spr_title_cursor.png` |
| `1 TURTLE` | (97,177)-(158,183) | 62×7 | Kept → `spr_title_menu_1turtle.png` |
| `2 TURTLES` | (96,193)-(166,199) | 71×7 | Kept → `spr_title_menu_2turtles.png` |

Exact FCEUX palette colors used on the title screen:

```
#000000 black        #FCFCFC white
#D82800 red-orange   #4CDC48 light green
#24188C dark blue    #009400 dark green
```

## Audio

`--soundrecord` at 44100 Hz mono, 16-bit PCM shows the copyright + title screen
are **digital silence** after the initial power-on click (~0.3 s). There is no
title theme to extract. APU music starts with character select / gameplay and
will be captured in a later milestone.
