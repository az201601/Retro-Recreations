# Super Mario Bros. title screen — GameMaker: Studio 1.4 (1.4.1760)

This is a **transfer kit, not a GameMaker project**. The graphics were extracted
from the supplied `Super Mario Bros. (Japan, USA).nes` with the headless FCEUX
Libretro core, with **no vision** — every number comes from the emulator's frame
buffer, not from eyeballing pixels. The result is pixel-exact: rebuilding the
title from the tiles below reproduces the captured frame with **0 pixel
difference**.

## What was extracted

`tools/fceux/smb_title.py` captures frame 90 of the live power-on (the resting
title screen — 12 colours, blue/red/peach/black on blue) and segments it into the
NES's native 8×8 grid. The frame is tile-based: 960 cells collapse to **103
unique 8×8 tiles**. Those, plus the 30×32 placement map (the "nametable") and the
12-colour palette, *are* the exact title.

> Note: the FCEUX Libretro core does **not** expose pattern-table or palette RAM
> through `retro_get_memory_*`, and its `VIDEO_RAM` nametable does not align to
> the rendered frame under any CHR-bank / shift / decode test we ran. So the
> nametable is derived directly from the frame instead. This is exact by
> construction and verified by a round-trip check.

## Assets in `assets/title/`

| File | Purpose |
|---|---|
| `title_captured.png` | The raw captured title frame (reference). |
| `title_render.png` | Rebuild from tiles+map — identical to the capture (sanity). |
| `title_nocopy.png` | Title with the copyright band removed (rows 21–25 blanked). |
| `atlas.png` | The 103 unique tiles packed into a sheet (1×, 8px each). |
| `atlas_strip.png` | Same 103 tiles as **one horizontal 8×8 subimage strip** → `spr_title_tiles`. |
| `nametable.json` | 30×32 tile-id map (the nametable). |
| `modified_nametable.json` | Same, with the copyright band blanked. |
| `palette.json` | The 12 exact RGB colours. |
| `font_full_strip.png` | **Complete** SMB-style 8×8 font → `spr_title_font`: subimage 0 = space, 1–26 = A–Z, 27–36 = 0–9. White ink on transparent. |
| `font_full.json` | char → CHR-tile + subimage reference. |
| `cjk_font_strip.png` | Hand-authored **16×16** SMB-style CJK font → `spr_cjk_font`: 4 subimages, order 忐,忑,的,心. White ink on transparent. |
| `cjk_font.json` | CJK glyph order + codepoints. |
| `font_strip.png` / `font.json` | earlier starter subset (kept for reference; use `font_full_*` instead). |
| `layout.txt` | Human-readable map of which rows hold art vs. text. |

The backdrop blue in the extracted art is RGB **(93, 150, 255)** — FCEUX's
emulated video colour. The canonical NES hardware palette value is **(36, 24,
142)**; swap `draw_clear(...)` in `obj_title_draw.gml` if you want hardware
accuracy (the tile atlas is already coloured, so only the clear needs changing).

## Import into your project

1. Create a room `rm_title`, **256 × 240**, room speed **60**, no views, no
   background, set as the first room. Disable texture interpolation and use
   integer scaling so the NES pixels stay sharp.
2. Import **`atlas_strip.png`** as a sprite `spr_title_tiles`: 8×8 subimages,
   **103 frames, horizontal strip**, origin (0, 0), transparency retained.
   Subimage index **equals the tile id** in `nametable.json`.
3. Import **`font_full_strip.png`** as a sprite `spr_title_font` the same way (one
   8×8 frame per glyph, 37 frames: subimage 0 = space, 1–26 = A–Z, 27–36 = 0–9).
4. Import **`cjk_font_strip.png`** as a sprite `spr_cjk_font`: **16×16** frames,
   **4 subimages** in the order 忐,忑,的,心 (white ink on transparent).
4. Create a script `scr_draw_title_text` from `gml/title/scr_draw_title_text.gml`.
5. Create a script `scr_draw_title_mixed` from `gml/title/scr_draw_title_mixed.gml`
   (draws the Latin + CJK subtitle on one line).
5. Create an object `obj_title` (**no sprite**), place one instance at (0, 0) in
   `rm_title`, and paste these event files into the matching events:

   | Event | File |
   |---|---|
   | Create | `obj_title_create.gml` |
   | Step → Step | `obj_title_step.gml` |
   | Draw → Draw | `obj_title_draw.gml` |
   | Destroy | `obj_title_destroy.gml` |
   | Other → User Defined 0 | `obj_title_user0.gml` |
   | Other → User Defined 1 | `obj_title_user1.gml` |

   `obj_title_create.gml` defines the embedded nametable (`title_nt[960]`),
   dimensions, palette, and the font lookup — paste its **entire** contents into
   Create.

## Modifying the title

- **Remove the copyright:** the original `©1985 NINTENDO` band is rows 21–25. In
  Create, set `title_show_copyright = false`, or just draw `spr_title` from
  `title_nocopy.png`. (The generator already wrote `modified_nametable.json`.)
- **Add "REIMAGINED" / the fan-project line:** `obj_title_draw.gml` already calls
  `scr_draw_title_text("REIMAGINED", 88, 128)` (centered) and
  `scr_draw_title_mixed("A FAN PROJECT BY 忐忑的心202301", 4, 146)`.
- The Latin part of the subtitle uses the **complete** SMB font in
  `font_full_strip.png` (`font_full.json`), which covers every letter A–Z and
  digit 0–9. "REIMAGINED" and the digits render fully with the original pixel font.
- The Chinese portion (忐忑的心) **cannot** fit in an 8×8 SMB tile, so it is rendered
  with a hand-authored **16×16** SMB-style CJK font in `cjk_font_strip.png`
  (`spr_cjk_font`, subimages 忐=0, 忑=1, 的=2, 心=3). The glyph bitmaps live in
  `tools/fceux/make_cjk_font.py` — edit any row and re-run to nudge a stroke.
  They are best-effort (no CJK font / vision was available to author them), so
  expect to tweak them to taste.

## Controls / current boundary

- **Enter** or gamepad **Start** fires `event_user(0)` — connect it to your
  new-game flow. **Shift** / **Select** resets the idle timer.
- No attract sequence, audio, or gameplay is built yet; `user0`/`user1` are
  placeholders. No nonexistent rooms are referenced.

## Regenerating

`tools/fceux/smb_title.py` (capture + exact extraction) →
`tools/fceux/find_chr.py` (validates the raw-ROM CHR decode at offset 32784) →
`tools/fceux/make_title_deliverables.py` (copyright strip + starter font) →
`tools/fceux/make_gms_assets.py` (GMS sprite strips, full font, `obj_title_create.gml`) →
`tools/fceux/make_cjk_font.py` (hand-authored 16×16 CJK font for 忐忑的心).
All need Pillow, numpy, and the built core at `tools/emu/fceux/fceux_libretro.so`.
The captured title frame is frame **90** (the resting screen), not frame 0.

ROM SHA-256:
`b5cb5eb40e5926403be364bd151ef98fa433a5aa82b24470e483f2fd90f48956`
