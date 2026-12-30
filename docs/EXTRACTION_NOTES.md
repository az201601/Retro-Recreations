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

`--soundrecord` at 44100 Hz mono, 16-bit PCM shows the copyright + title screens
have **no background music** — only the ~0.3 s power-on click, then digital
silence until the player acts.

### Title screen SFX (isolated by button probing with savestates)

Probing every NES button from a saved title state showed:

| Button | On-screen effect | Sound |
|---|---|---|
| Up / Down / Left / Right / A / B | none | none |
| **SELECT** | moves the green turtle-head cursor between `1 TURTLE` and `2 TURTLES` (toggles every press) | short ~0.44 s decaying chirp → `snd_menu_move.wav` |
| **START** | confirms the highlighted option and begins the transition | longer ~0.90 s repeating chirp → `snd_menu_confirm.wav` |

- `snd_menu_move.wav`: **0.4370 s** (19,273 samples at 44,100 Hz), mono
  16-bit PCM, peak 5188/32767. Dominant partials ~1100 Hz and ~3300 Hz,
  decaying over ~0.42 s. Recorded at NTSC frame 297 (30 frames after the
  title appears at frame 267).
- `snd_menu_confirm.wav`: **0.9001 s** (39,693 samples at 44,100 Hz), mono
  16-bit PCM, peak 5151/32767. Repeating ~4-note chirp (~900 / 1140 / 1440 /
  2720 Hz) decaying over ~0.89 s.
- Both keep the original FCEUX APU amplitude (no gain applied) so they sit
  naturally below later music.
- Extraction: `tools/extract/capture_cursor_sfx.lua` records FCEUX's APU while
  pressing SELECT twice then START once, logging each `emu.framecount()`;
  `tools/extract/extract_cursor_sfx.py` crops each sound using the NTSC frame
  length (44100 / 60.0988 = 733.80 samples/frame) with 5 ms padding and 5 ms
  edge fades.

## Character select ("SELECT YOUR TURTLE")

Reached by confirming the title (START). Music starts at frame ~430.

### Pixel map (256 × 240)

| Element | Bounding box (x0,y0)-(x1,y1) | Size | Notes |
|---|---|---|---|
| Header `SELECT YOUR TURTLE` | (56,25)-(198,31) | 143×7 | → `spr_char_select_header.png` |
| Gold frames (×4) | (40,40)-(119,119), (136,40)-(215,119), (40,136)-(119,215), (136,136)-(215,215) | 80×80 each | → `spr_char_select_frame.png` (border only, interior transparent) |
| Portraits (×4, colored + gray) | interiors (48,48)-(111,111), (144,48)-(207,111), (48,144)-(111,207), (144,144)-(207,207) | 64×64 each | 0=Leonardo (katana), 1=Michelangelo (nunchaku), 2=Donatello (bo), 3=Raphael (sai) |
| 1P badge | (40,34)-(63,58), drawn at `(box_x, box_y−6)` | 24×25 | clean speech-bubble cutout; transparent outside the NES sprite mask |
| 2P badge | (136,34)-(159,58), drawn at `(box_x, box_y−6)` | 24×25 | clean speech-bubble cutout; transparent outside the NES sprite mask |

Each badge is cut from its six 8×16 NES sprites. Only nonzero sprite pixels
are opaque, including the intentional black interior; underlying screen
pixels outside that mask are transparent. Badges blink: 18 frames visible,
18 hidden (36-frame cycle, measured from 60 consecutive FCEUX frames).

### Controls (button probing from a saved char-select state)

| Button | Effect | Sound |
|---|---|---|
| Up/Down/Left/Right | move highlight in 2×2 grid, wraps on both axes | `snd_char_move.wav` (~0.25 s, dominant ~1100 Hz) |
| **A** | lock turtle (portrait blanks, transition) | `snd_char_confirm.wav` (~0.40 s) |
| B / Start / Select | nothing | — |

2P mode flow: P1 moves → A locks P1 → P2 moves (starts on Michelangelo)
→ A locks P2 → transition. Both badges blink in sync.

### Audio

- `bgm_char_select.wav`: **7.4544 s** (328,739 samples at 44,100 Hz), the
  exact NES music loop. Music onset is at sample 315584 = 7.156 s
  (frame 430). APU register-write logging shows the first music writes at
  frame 430; the repeating sequence at frame 431 matches frame **879 =
  431 + 448**, with the pattern continuing every 448 frames. Thus the loop is
  **448 NTSC frames** (448 × 44100 / 60.0988118623 = 328,739 rounded
  samples = 7.4544 s). The segment is cut with no edge fades so that the
  real attack at sample 0 is preserved; iterations are musically identical
  but not sample-identical because of NES APU phase, so GMS loops this one
  segment (tick "Loop").
- `snd_char_move.wav` / `snd_char_confirm.wav`: isolated by subtracting
  the baseline WAV from press WAVs (deterministic emulation; music
  cancels). First 0.25 s / 0.40 s after the press at frame 600, 5 ms
  edge fades, no gain. Peaks ~5300/32767 (same APU level as title SFX).
- Extraction: `tools/extract/capture_char_select_audio.lua` (MODE 0/1/2)
  + `tools/extract/extract_char_select_audio.py`.
- Graphics: `tools/extract/capture_char_select.lua` +
  `tools/extract/process_char_select.py`. Layer-order validation with the
  saved sprites reproduces all four 1P badge-visible/hidden captures and the
  initial 2P pair pixel-perfectly (zero differing pixels).

## Scene 1 intro, typewriter text, and audio

`tools/extract/capture_stage1.lua` reaches the title, starts a 1P game,
confirms Leonardo, and captures 1001 consecutive frames from the final A
press. `tools/extract/process_stage1.py` converts those frames into the GMS
assets without keeping the raw PPMs in the repository.

All offsets below are relative to the final character-select A press. The
intro room starts at offset 139, so its frame 0 is A+139.

| A offset | Intro frame | Screen |
|---|---:|---|
| 139–385 | 0–246 | City cutscene, 247 frames |
| 386–389 | 247–250 | Black, 4 frames |
| 390–641 | 251–502 | Rooftop cutscene, 252 frames |
| 642–680 | 503–541 | Black, 39 frames |
| 681–888 | 542–749 | Typewriter text and fade, 208 frames |
| 889–957 | 750–818 | Black, 69 frames |
| 958 | 819 | Gameplay starts |

The text is drawn on an 8×8 character grid:

| Line | Text | Origin |
|---|---|---|
| 1 | `SCENE 1` | `(96,80)` |
| 2 | `FIRE! WE GOTTA GET` | `(16,104)` |
| 3 | `APRIL OUT !!` | `(128,128)` |

The first text frame is A+681. Each glyph appears fully formed in dark gray
(`#747474`) for three frames, light gray (`#BCBCBC`) for three frames, then
white (`#FCFCFC`). The exact per-character onset table is in
`gms/stage_intro/obj_stage_intro_Create.gml`. After typing, the complete text
is white for 115 frames, light gray for 10 frames, dark gray for 10 frames,
and then black for 69 frames.

The font atlas contains 18 glyphs in an 8×8 grid with three color rows. The
city and rooftop sheets contain 64 frames each in an 8×8 grid; the last
sheets contain 55 and 60 valid frames respectively. Import each sheet as one
image and use 256×240 `draw_sprite_part` source offsets. Controlled 2P key-frame
captures matched the 1P cutscene and text frames; gameplay/HUD variants are
not part of this intro extraction.

### Scene 1 audio

`tools/extract/capture_stage1_audio.lua` records two matched FCEUX passes:
an intro pass with the final character-select A press and a baseline pass
without it. Both advance 1200 frames after the same landmark. The processor
verifies that the WAVs are identical before the press, then extracts the intro
mix without changing its gain.

The resulting `assets/audio/stage_intro/snd_stage1_intro.wav` is 44100 Hz,
mono, 16-bit PCM, 600,975 samples (13.6276 seconds), aligned to intro frame 0.
It preserves the ROM's intro music and sound effects, including the measured
leading silence. The old character-select tail is removed before the first
intro sound at emulator frame 653.130 in the reference capture (intro frame
47.130). Gameplay audio is excluded at emulator frame 1424.082, before the
visual gameplay transition at frame 1425. The output ends with the measured
blackout; it does not include gameplay music.

Gameplay audio (stage music/SFX) will be captured in a later milestone.
