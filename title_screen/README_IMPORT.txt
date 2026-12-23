# Super Mario Bros. Title Screen -- "Kiwi Edition" (GameMaker Studio 1.4.1760)

A pixel-accurate recreation of the NES **Super Mario Bros.** title screen, measured and verified frame-by-frame against **FCEUX v2.6.6** running the real ROM (`Super Mario Bros. (Japan, USA).nes`).

### What was customized (per your choices)
- **`(C)1985 NINTENDO` removed completely.** Those 14 background tiles (`x=104..215, y=120..127`) are pure NES sky blue `RGB(93, 150, 255)` -- no leftover pixels or palette tint.
- **`"Kiwi Edition"`** in logo peach `RGB(255, 190, 178)` with a 1px NES black drop shadow, on the brown signboard right next to `SUPER` (pixels `x=135..202, y=49..56`).
- **`"A Fan Project by KiwiTasticStreamer"`** in NES white `RGB(255, 255, 255)`, centered horizontally (`x=13..242`, ink `y=123..130` including descenders) in clear sky between the board and the menu.
- **Menu text and cursor positions stay 100% original:** `1 PLAYER GAME` at `y=144`, `2 PLAYER GAME` at `y=160`, mushroom cursor at `(72, 144)` (1P) or `(72, 160)` (2P).
- **Coin color shimmer** (`48`-frame cycle), **SELECT** toggling 1P/2P, and **START** playing the authentic `WORLD 1-1` lives card sequence followed by **`room_goto(rm_world1_1)`**.

### What is (and is not) in this folder
- `assets/` -- PNG sprites/backgrounds (scale 1, exact NES pixels).
- `gml/` -- **plain `.gml` text files only** (`obj_title` Create/Step/Draw code + one helper script).
- `manifest.json` -- machine-readable reference of every position, size, color, subimage and timing.
- **There are NO `.gmx` files and NO `.project.gmx` / project files** (by request). You import the PNGs into your own GameMaker Studio **1.4.1760** project and paste/import the `.gml` text.

---

## 1. Room settings (`rm_title` -- or any room you like)

Create a room (for example `rm_title`) and open its **Settings** tab:

| Setting | Value | Why |
|---|---|---|
| Width | **`256`** | Exact NES horizontal resolution |
| Height | **`240`** | Exact NES vertical resolution |
| Speed (FPS) | **`60`** | Real NTSC NES runs at `60.0988` fps (`room_speed = 60` is within 0.16%) |

Drag `rm_title` to the **top of the `Rooms` folder** in GMS's resource tree so it is the first room when you press **F5** (Play) -- or test later once your game starts from another room.

---

## 2. Import the sprite PNGs into GMS 1.4

**Important naming rule:** the GML code looks up sprites by their **resource name in GMS** (like `spr_coin`), not by PNG filename. Give each GMS sprite the exact **Name** shown in column 1 below.

### 2A. The 5 single-frame sprites (normal `Load Sprite`)

For each row below: go to **`Resources > Create Sprite`** (or right-click the `Sprites` folder -> `Create`):
1. Type the exact name from column 1 into the **Name:** box.
2. Click **Load Sprite** and pick the PNG from column 2 (`title_screen/assets/`).
3. Check **Origin** is **Top Left (`X = 0, Y = 0`)** -- *not* Center!
4. Keep **`Transparent` ticked** and **`Smooth edges` unticked** (so alpha stays clean and pixels stay sharp), then click **OK**.

| Name this sprite in GMS | PNG file in `title_screen/assets/` | Size & frames | Contents |
|---|---|---|---|
| `spr_bg_title` | `spr_bg_title.png` | `256x240` (1 subimage, opaque RGB) | Sky, `SUPER MARIO BROS.` board, HUD labels/numbers (`MARIO 000000`, coin counter `00`, `WORLD 1-1`, `TIME` with blank time digits), menu strings `1 PLAYER GAME` / `2 PLAYER GAME`, `TOP- 000000`, hills, bush, ground. (No copyright, no cursor, no coin icon tile -- coin and cursor are sprites so they can animate/move.) |
| `spr_mario_stand` | `spr_mario_stand.png` | `16x16` (1 subimage, RGBA) | Standing Mario on transparent background (SPR pattern table `$0000`, SPR palette 0). |
| `spr_cursor` | `spr_cursor.png` | `8x8` (1 subimage, RGBA) | Mushroom cursor (BG tile `0xCE` in BG palette 1: peach stem, brown cap, black outline). |
| `spr_title_edition` | `spr_title_edition.png` | `68x8` (1 subimage, RGBA) | `"Kiwi Edition"` in logo peach `(255,190,178)` with 1px black drop shadow. |
| `spr_title_credit` | `spr_title_credit.png` | `230x8` (1 subimage, RGBA) | `"A Fan Project by KiwiTasticStreamer"` in NES white `(255,255,255)`. |

### 2B. The 2 horizontal-strip sprites (`spr_coin` and `spr_smb_font`)

These two PNGs are horizontal strips. Import them through the GMS 1.4 Sprite Editor's **Create from Strip** command so each `8x8` cell becomes its own subimage. Do not leave either strip as one wide subimage.

**Exact steps for `spr_coin`** (repeat for `spr_smb_font` with the values in parentheses):
1. Go to **`Resources > Create Sprite`** and set **Name** to exactly **`spr_coin`** (`spr_smb_font` for the font).
2. Click **Edit Sprite** to open the Sprite Editor.
3. In the Sprite Editor, choose **`File > Create from Strip`** (some builds label it **`Create Sprite from Strip`**), then select `title_screen/assets/spr_coin.png` (`spr_smb_font.png` for the font).
4. In the strip dialog, set **Number of images** to **`4`** (`64` for the font), **Images per row** to that same number, **Image width** to **`8`**, **Image height** to **`8`**, both cell offsets to **`0`**, both pixel offsets to **`0`**, and both separations to **`0`**. These strips have one row, no padding, and no gaps.
5. Confirm the sprite shows **4** (`64`) subimages, each **`8x8`**. Set **Origin** to **Top Left (`0, 0`)**, keep **`Transparent` ticked** and **`Smooth edges` unticked**, then click **OK**.

The PNG files are exactly `spr_coin.png` (`32x8`, 4 cells) and `spr_smb_font.png` (`512x8`, 64 cells). There are 7 sprite assets total; the two strips remain single PNGs in `assets/` and are split into GMS subimages during import.

#### What is inside `spr_coin` (4 subimages)
| Subimage | Used for | Colors |
|---|---|---|
| `0` | Title coin phase 1 (24 frames per cycle) | Body `0x27` = `RGB(255,154,56)`, authentic NES rim pixels |
| `1` | Title coin phase 2 (8 frames) and phase 4 (8 frames) | Body `0x17` = `RGB(203,77,12)`, same rim |
| `2` | Title coin phase 3 (8 frames) | Body `0x07` = `RGB(125,8,0)` (deep red), same rim |
| `3` | **`WORLD 1-1` lives card coin icon (static)** | Body `0x27` `(255,154,56)` plus authentic NES card rim pixels (drawn over black background) |

---

## 3. Create the helper script `scr_draw_smb_text`

1. Go to **`Resources > Create Script`**.
2. Set the script's **Name** (top box) to exactly **`scr_draw_smb_text`**.
3. Open `title_screen/gml/scr_draw_smb_text.gml` in **Notepad** (or any text editor), select all (`Ctrl+A`) and copy (`Ctrl+C`).
4. Paste it into GMS's script code window (`Ctrl+V`), **replacing** everything that was there by default.
5. Click the green checkmark (or `File > Save`) to close.

**Required initialization:** `obj_title_Create.gml` sets `global.smb_charset` once. GMS runs the Create event before the first Draw event, so this helper uses that value directly. Do not add a `variable_global_exists` guard; GMS 1.4.1760 marks that function obsolete.

**What this script does:** `scr_draw_smb_text(text, x, y)` draws any string of `0-9`, `A-Z`, `a-z`, `-` (space `' '` leaves an 8px blank) using **`spr_smb_font`** on an **8px grid**, just like NES nametable font tiles:
- `'0'..'9'` -> subimages `0..9`
- `'A'..'Z'` -> subimages `10..35`
- `'a'..'z'` -> subimages `36..61`
- `'-'` -> subimage `62` (ROM BG tile `0x28`)
- **Space `' '`** -> draws nothing, advances `x` by `8` pixels.

### About the multiplication-sign glyph and ASCII safety (`subimage 63`)
Subimage **`63`** (the 64th and last frame of `spr_smb_font`) is the NES multiplication cross from **BG tile `0x29`** -- the exact count marker used before `00` on the HUD and before `3` next to Mario on the lives card.

- To draw it, always use its subimage number directly:
  ```gml
  draw_sprite(spr_smb_font, 63, x, y);
  ```
- **Why it is NOT inside `global.smb_charset` or a GML text string:** the multiplication sign is non-ASCII (UTF-8 uses a two-byte sequence). Legacy GMS 1.4 string functions like `string_char_at` and `string_pos` may count bytes or single-byte characters on Windows, shifting indexes after that character. Keeping all four `.gml` files **100% pure ASCII** (verified) eliminates this encoding and locale risk.
- Note on `a-z` in `spr_smb_font`: original NES HUD font only had uppercase `A-Z`; `0..61` uses the real ROM uppercase/digit glyphs and matching custom 8x8 lowercase drawn on the same baseline (row 6) so all 64 cells fit cleanly on the `8x8` grid.

---

## 4. Create the object `obj_title` and add the 3 events

1. Go to **`Resources > Create Object`**.
2. Set **Name:** to **`obj_title`**.
3. Leave **Sprite** blank (`<no sprite>`) -- the Draw event draws everything itself. Keep **Visible** ticked and **Persistent** unticked (defaults).
4. Add the **Create** event:
   - Click **`Add Event`** -> choose **`Create`**.
   - Click the **`Execute Code`** action icon (blue `Code` icon in the Actions tab) to open the code editor.
   - Open `title_screen/gml/obj_title_Create.gml` in a text editor, copy all, paste into the code window, click the green checkmark.
5. Add the **Step** event:
   - Click `Add Event` -> **`Step`** -> **`Step`** (normal Step, not Begin/End Step).
   - Add **`Execute Code`**, paste `obj_title_Step.gml`, click green checkmark.
6. Add the **Draw** event:
   - Click `Add Event` -> **`Draw`** -> **`Draw`** (the normal `Draw` option).
   - Add **`Execute Code`**, paste `obj_title_Draw.gml`, click green checkmark.

---

## 5. Point `room_goto` to your World 1-1 room, then place in room

Inside `obj_title_Create.gml` you will see:

```gml
target_room = rm_world1_1;
```

- `rm_world1_1` is a **GMS room asset name**, not a string.
- **When you press F5 (Play), GameMaker Studio 1.4 resolves `rm_world1_1` at compile time.** If your project does not have a room asset named `rm_world1_1`, GMS will give a *"Symbol/variable not found"* or non-room resource error.
- **Fix (pick one):**
  - **Option A:** In your project, create a room named **`rm_world1_1`** (your World 1-1 level room). No GML edits needed!
  - **Option B:** Open `obj_title` -> **Create** event and change `target_room = rm_world1_1;` to your own room's exact name, for example `target_room = rm_level1;`.

Now in your title room (`rm_title`, `256x240`, speed `60`):
- Open the room's **Objects** tab and place **one instance of `obj_title`** (preferably at `X = 0, Y = 0`; because our `Draw` uses fixed screen coordinates like `draw_sprite(..., 0, 0)` rather than instance `x, y`, the artwork always lands at the exact NES pixel positions).
- Press **F5** (with `rm_title` first in the `Rooms` folder) to test.

---

## 6. Default keys and gameplay notes

| Action | Keyboard key in default code | Behavior |
|---|---|---|
| **START** | **`Enter`** (`vk_enter`) | Starts the `WORLD 1-1` transition (145 frames ~ `2.42s`), then `room_goto(target_room)`. |
| **SELECT** | **`Shift`** (`vk_shift`) -- mapped to Shift by default | Toggles mushroom cursor `(72,144)` (1P) <-> `(72,160)` (2P) and back, using `keyboard_check_pressed` (one toggle per press -- holding Shift will not flicker). |
| `UP` / `DOWN` / `A` | -- | Do nothing on the title menu (matches real NES SMB1). |

- **Remapping keys:** edit `START_KEY` and `SELECT_KEY` at the top of **`obj_title` -> Create**:
  - Virtual keys: `vk_enter`, `vk_shift`, `vk_control`, `vk_space`, `vk_up`, etc.
  - Letter keys: use `ord('Z')` or `ord('X')` (quotes around the letter -- **not** `ord_z`, which is not a GML constant).
- **2P START looks identical to 1P START on NES:** verified directly in FCEUX (`0` pixel difference) -- both show `MARIO` at top-left and `3` lives, because Player 1 (Mario) always takes the first turn in a 2-player game.
- **Audio on the title screen itself is silent (authentic):** PCM capture in FCEUX confirmed **0 sound samples** on title idle, coin shimmer, SELECT press, and during the START transition into the lives card. Overworld BGM only begins inside the World 1-1 level itself, so play your level music in **`rm_world1_1`**, not `obj_title`.
- **Attract demo is intentionally not auto-started:** real NES hardware starts walking Mario off around ~478 idle frames after settle (`frame 513` from power-on) and scrolls into the attract demo at ~`525` idle frames (~8.5s), and pressing SELECT resets that countdown. Here `obj_title` stays calmly on the title screen until START so the user isn't thrown into an unmade demo.
- **No board/world HUD is drawn as a single sky image on the card:** notice `obj_title_Draw.gml` draws the lives card's HUD strings through `spr_smb_font` on a black rectangle rather than pasting `spr_bg_title`, which is why the card background is pure NES black `RGB(0,0,0)` instead of blue sky.

---

## 7. Optional crisp pixel scaling (avoid blurry pixels)

By default GMS 1.4 uses an application surface of room size (`256x240`) and scales it to the window -- which can blur pixels on non-integer sizes if interpolation is enabled:
1. Open **`Global Game Settings > Windows > Graphics`** and **untick `"Interpolate colours between pixels"`**.
2. For crisp integer scaling, at the bottom of `obj_title` **Create** event there are 3 commented lines you can uncomment:
   ```gml
   surface_resize(application_surface, 256, 240);
   window_set_size(512, 480);   // exact 2x integer scale (3x would be 768x720)
   window_center();
   ```

---

## 8. Exact measured reference values (NES / FCEUX)

### Master palette RGB values (from FCEUX's active master palette `palo` -- identical to `screenshot()` RGB)
| NES index | Color name | RGB | Hex |
|---|---|---|---|
| `0x0F` | Black | `RGB(0, 0, 0)` | `#000000` |
| `0x00` | Grey (boot) | `RGB(117, 117, 117)` | `#757575` |
| `0x22` | Sky blue | `RGB(93, 150, 255)` | `#5D96FF` |
| `0x30` | Pure white (HUD/text) | `RGB(255, 255, 255)` | `#FFFFFF` |
| `0x36` | Logo peach (`Kiwi Edition` face, mushroom stem) | `RGB(255, 190, 178)` | `#FFBEB2` |
| `0x17` | Brown (board fill, cap, coin `0x17` phase) | `RGB(203, 77, 12)` | `#CB4D0C` |
| `0x27` | Coin orange / Mario skin | `RGB(255, 154, 56)` | `#FF9A38` |
| `0x07` | Coin dark red phase | `RGB(125, 8, 0)` | `#7D0800` |
| `0x16` | Mario red | `RGB(219, 40, 0)` | `#DB2800` |
| `0x18` | Mario hair/overall trim (SPR pal 0 color 3 in FCEUX) | `RGB(138, 113, 0)` | `#8A7100` |

### Positions (all are top-left of sprite/cell)
- HUD `y=16`: `MARIO` `(24,16)`, `WORLD` `(144,16)`, `TIME` `(200,16)` (TIME digits area `(200,24)` stays empty on title AND on lives card).
- HUD `y=24`: `000000` `(24,24)`, coin icon `(88,24)`, multiplication-sign glyph `(96,24)`, `00` at `(104,24)`, `1-1` at `(152,24)` (`1` at `152`, `-` at `160`, `1` at `168`).
- `TOP-` at `(96,184)`, `000000` at `(136,184)` (already inside `spr_bg_title`).
- Standing Mario: `(40,193)` on title (`y=193..208`, standing on ground row `y=208`); `(96,105)` on lives card (`y=105..120`).
- Mushroom cursor: `(72, 144 + 16*menu_index)` (`y=144` for 1P, `y=160` for 2P).
- `WORLD 1-1` center line on card: `y=80`, characters on `x = 88, 96, 104, 112, 120`, space `128`, `1` at `136`, `-` at `144`, `1` at `152` (`scr_draw_smb_text("WORLD 1-1", 88, 80)` gives exactly this).
- Lives row on card: Mario `(96,105)`, multiplication-sign glyph `(120,112)`, `3` `(144,112)`.
- Lives card coin outline quirk: on NES's card, `PALRAM` slot `15` is `0x1C` during card setup (`0x1C` renders via FCEUX master palette RGB `(0,130,138)` on 7 rim pixels of coin tile `0x2E`, just as on hardware's palette RAM layout at that point). Subimage `3` of `spr_coin` includes those exact pixels so our card matches FCEUX's real screenshot with **0 pixel difference** on every one of the `61,440` pixels.

### Timing summary (`room_speed = 60`)
**Coin shimmer (on title idle):** `coin_t` loops `0..47` every `48` frames (`0.8s`):
- `0..23` (24 frames): subimage `0` (`0x27` orange)
- `24..31` (8 frames): subimage `1` (`0x17` brown)
- `32..39` (8 frames): subimage `2` (`0x07` dark red)
- `40..47` (8 frames): subimage `1` (`0x17` brown again)

**After START is pressed** (press frame has `sk=0` drawn immediately):

| `sk` drawn | Duration | Screen drawn |
|---|---|---|
| `0` | 1 frame | Full title (NES `k=1`) |
| `1..2` | 2 frames | Title with standing Mario hidden (NES `k=2..3` -- cursor, coin, tag, credit remain) |
| `3` | 1 frame | Solid sky blue `RGB(93,150,255)` (NES `k=4`, `PPUMASK=0x06` backdrop `$22`) |
| `4..8` | 5 frames | Solid black `RGB(0,0,0)` (NES `k=5..9`) |
| `9..144` | 136 frames (~2.27s) | `WORLD 1-1` lives card (NES `k=10..145`) |
| `sk` reaches `145` | next Step | `room_goto(target_room)` (targets `rm_world1_1` by default) |

---

## 9. How this was verified against FCEUX

All assets are scale-1 extractions from a fresh FCEUX v2.6.6 run of the real ROM, and we verified two ways:
1. **`tools/verify_title_assets.py`** loads the PNGs from `title_screen/assets/` and draws them with GML-equivalent `draw_sprite` subimage logic.
2. **`tools/verify_title_gml.py`** parses and **executes the actual text of the 4 `.gml` files** in `title_screen/gml/` (including `for` loops, `string_char_at`, `string_pos`, `keyboard_check_pressed`, and `room_goto`) and compares their Draw output against fresh FCEUX screenshots.

**Verified results:**
- Title 1P in all 3 coin shimmer phases (`0x27`, `0x17`, `0x07`) and title 2P after SELECT: **0 pixel differences** vs FCEUX for sky, board, HUD, menu, `TOP- 000000`, hills, bush, ground, Mario, cursor and coin; copyright area in `spr_bg_title.png` is **100% pure sky `(93,150,255)`**; `"Kiwi Edition"` and credit occupy only their intended clean regions above.
- Holding Shift (`SELECT` held with `keyboard_check_pressed`) does **not** re-toggle; `UP`/`DOWN`/`A` do **not** change `menu_index`.
- START sequence sky frame (`sk=3`), all black frames (`sk=4..8`), and the lives card (`sk=9..144` tested at NES `k=10, 40, 100, 145`): **0 pixel differences out of all 61,440 pixels** vs FCEUX `screenshot()` (2P card also matches 1P card with `0` diff).
- `room_goto(target_room)` triggers only after all `sk=0..144` frames have been drawn.
- Proof screenshots from this verification are saved in the repo's `captures/smb_ref/` folder (`verify_title_1p.png`, `verify_title_2p.png`, `verify_intro_card.png`, `verify_sequence_sheet.png`).
