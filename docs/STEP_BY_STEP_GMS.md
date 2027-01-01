# Step-by-step transfer guide — GMS 1.4.1760 (Title Screen)

This guide moves the extracted title screen into **GameMaker: Studio 1.4.1760**.
Every file you need is in `assets/graphics/title/` and `gms/title/`.

> **Target look:** exact NES 256×240 pixels shown at 3× integer scale (768×720),
> black background, TMNT II "The Arcade Game" logo, `1 TURTLE` / `2 TURTLES`
> with the green turtle-head cursor. **No** copyright screen, **no** ULTRA Games
> logo, **no** "© KONAMI 1990", **no** attract/demo.
>
> **Getting a black screen?** See `docs/TROUBLESHOOTING_BLACK_SCREEN.md` — start
> with views **disabled** + scale 1x, check the Compile/Output window for errors,
> and use the **no-views** setup in step 5.

---

## 1. Create the project

1. Open **GameMaker: Studio 1.4.1760**.
2. `File → New Project` → name it `TMNT2_NES_Recreation` (or similar) in an empty folder.
3. Leave the default project settings; we will set the room size explicitly.

---

## 2. Import the 4 title sprites

In the **Resource tree**, right-click **Sprites → Create Sprite** and repeat for
each file below. Name the sprite **exactly** as in the left column (the GML code
uses these names).

| Sprite name | File in `assets/graphics/title/` | Size | Origin (X,Y) |
|---|---|---|---|
| `spr_title_logo` | `spr_title_logo.png` | 176 × 65 | `(0, 0)` |
| `spr_title_menu_1turtle` | `spr_title_menu_1turtle.png` | 62 × 7 | `(0, 0)` |
| `spr_title_menu_2turtles` | `spr_title_menu_2turtles.png` | 71 × 7 | `(0, 0)` |
| `spr_title_cursor` | `spr_title_cursor.png` | 16 × 13 | `(0, 0)` |

For each sprite:

1. In **Sprite Properties**, click **Import** and pick the PNG.
2. Set **Origin X = 0**, **Origin Y = 0** (click "Top Left" in the origin picker).
3. Make sure **"Transparent"** is ticked (GMS 1.4 reads the PNG alpha channel;
   pure black became transparent during extraction).
4. Leave **"Smooth edges" / interpolation** off (we also disable it in code).

> Optional: `bg_title_clean.png` is a ready-made 256×240 cleaned screen if you
> ever want a single-image fallback instead of the four sprites. It is **not**
> needed for the code below.

---

## 2b. Import the two title sounds

In the **Resource tree**, right-click **Sounds → Create Sound** and repeat for
both files:

| Sound name | File in `assets/audio/title/` | Original NES trigger | Length |
|---|---|---|---|
| `snd_menu_move` | `snd_menu_move.wav` | **SELECT** — moves the turtle-head cursor between `1 TURTLE` and `2 TURTLES` | 0.437 s |
| `snd_menu_confirm` | `snd_menu_confirm.wav` | **START** — confirms the highlighted option | 0.900 s |

For each sound:

1. Name it **exactly** as in the table (the GML code uses these names).
2. Click **Import** and pick the WAV (44100 Hz, mono, 16-bit PCM — GMS 1.4
   reads it natively).
3. Leave **Volume = 1.0**, tick **Preload** (so there is no delay on first
   play), and click **OK**.

> Both are exact FCEUX APU captures at their original amplitude (peak ~5200 of
> 32767) so they sit naturally below the later character-select music.

---

## 3. Create the title object

Right-click **Objects → Create Object**, name it **`obj_title`**.

Add these three events and paste the matching file from `gms/title/`:

| Event in GMS | Paste contents of |
|---|---|
| **Create** | `gms/title/obj_title_Create.gml` |
| **Step** | `gms/title/obj_title_Step.gml` |
| **Draw** | `gms/title/obj_title_Draw.gml` |

In the object's **Sprite** field leave it as `<no sprite>` — the Draw event
renders the four sprites itself.

Quick summary of what the code does:

- `Create`: disables texture interpolation, initialises `global.player_count = 1`
  and `menu_index = 0`, stores the native NES coordinates.
- `Step`: `Up`/`Down` (or `W`/`S`) moves the turtle cursor and plays
  `snd_menu_move` when the selection actually changes; `Z`, `X`, `Space` or
  `Enter` plays `snd_menu_confirm` and goes to `rm_char_select`.
- `Draw`: draws the logo at `(40,63)`, both menu lines, and the cursor at
  `(72,174)` or `(72,193)`.

---

## 4. Create a placeholder next room (so the confirm works)

Right-click **Objects → Create Object**, name it
**`obj_char_select_placeholder`** and add:

| Event | Paste contents of |
|---|---|
| **Create** | `gms/char_select/obj_char_select_placeholder_Create.gml` |
| **Step** | `gms/char_select/obj_char_select_placeholder_Step.gml` |
| **Draw** | `gms/char_select/obj_char_select_placeholder_Draw.gml` |

This is a text-only stand-in for the real *SELECT YOUR TURTLE* character-select
screen we will build in the next milestone. `Esc`/`Backspace` returns to title.

---

## 5. Create the two rooms

### Room 1: `rm_title`

1. **Rooms → Create Room**, name it **`rm_title`**.
2. In **Room Properties**:
   - **Width = 256**, **Height = 240** (exact NES resolution).
   - **Background colour = black** (`#000000`) and tick **"Draw Background Color"**.
   - Remove any default background/tile layers if present (or leave empty).
3. **Scaling — choose ONE of these two options:**

   **Option A (recommended — simplest, no views):**
   - In the **Views** tab, **untick "Enable the use of Views"**.
   - Open **Global Game Settings → Windows → Scaling** and set **Scale = 3x**
     (or Fullscreen with "Keep aspect ratio"). The 256×240 room is drawn
     directly and scaled 3× to 768×720. No view configuration to go wrong.

   **Option B (view-based):**
   - Tick **"Enable the use of Views"**.
   - Tick **"Visible when room starts"** for **View 0** ← easy to miss, causes a
     black screen if unticked.
   - **View in room:** X=0, Y=0, W=**256**, H=**240**.
   - **Port on screen:** X=0, Y=0, W=**768**, H=**720** (exactly 3×).
   - Untick **"Follow object"** (no scrolling).
   - Press **Enter** after typing each number to commit it.

4. Drag **`obj_title`** onto the room at `(0, 0)`.

### Room 2: `rm_char_select`

1. Create a second room named **`rm_char_select`** with the same 256×240 size,
   black background, and the **same scaling option** as `rm_title`.
2. Place **`obj_char_select_placeholder`** at `(0, 0)`.

### Set room order

`Resource tree → Rooms` (or `Project → Set Room Order`) — make sure
**`rm_title` is the FIRST / initial room**, followed by `rm_char_select`.

---

## 6. Test

Press **F5** (Run):

- You should land directly on the title screen (no copyright screen).
- The ULTRA Games logo and "© KONAMI 1990" must be gone.
- `Up`/`Down` moves the green turtle head between `1 TURTLE` and `2 TURTLES`
  and plays `snd_menu_move` (the NES SELECT cursor chirp) each time.
- `Z`/`X`/`Space` plays `snd_menu_confirm` (the NES START confirm chirp) and
  shows the placeholder "SELECT YOUR TURTLE" screen with the chosen player
  count; `Esc` returns to the title.
- No demo should ever start on its own.

If the image looks blurry, confirm `texture_set_interpolation(false)` is in
`obj_title`'s Create event and that the View/Port ratio is exactly 3×.

---

## 7. Audio note

The NES title screen has **no background music** (verified by recording FCEUX's
APU from power-on through the title screen: only the ~0.3 s power-on click,
then digital silence). Its two sound effects are `snd_menu_move.wav` (SELECT,
cursor movement) and `snd_menu_confirm.wav` (START, confirm), imported in
step 2b. Character-select music and gameplay SFX will be extracted in the next
milestone.

---

## Checklist

- [ ] 4 sprites imported with origin `(0,0)`, exact names
- [ ] Sounds `snd_menu_move` and `snd_menu_confirm` imported (Preload ticked)
- [ ] `obj_title` with Create / Step / Draw code pasted
- [ ] `obj_char_select_placeholder` with Create / Step / Draw code pasted
- [ ] `rm_title` first room, 256×240, black background, views disabled + 3× window scale (or view 256×240 → port 768×720 with "Visible when room starts" ticked)
- [ ] `rm_char_select` second room with same scaling
- [ ] F5 run: correct colours, no legal logos, no demo

---

# Milestone 2 — Character Select ("SELECT YOUR TURTLE")

This replaces the placeholder from step 4 with the real screen.
All files are in `assets/graphics/char_select/`, `assets/audio/char_select/`
and `gms/char_select/` (`obj_char_select_*`).

## 8. Import the 12 character-select sprites

Right-click **Sprites → Create Sprite** for each file. Name each sprite
**exactly** as in the left column, origin `(0,0)`, **Transparent** ticked.

| Sprite name | File | Size |
|---|---|---|
| `spr_char_select_header` | `spr_char_select_header.png` | 143 × 7 |
| `spr_char_select_frame` | `spr_char_select_frame.png` | 80 × 80 |
| `spr_char_select_leo` | `spr_char_select_leo.png` | 64 × 64 |
| `spr_char_select_leo_gray` | `spr_char_select_leo_gray.png` | 64 × 64 |
| `spr_char_select_mikey` | `spr_char_select_mikey.png` | 64 × 64 |
| `spr_char_select_mikey_gray` | `spr_char_select_mikey_gray.png` | 64 × 64 |
| `spr_char_select_donnie` | `spr_char_select_donnie.png` | 64 × 64 |
| `spr_char_select_donnie_gray` | `spr_char_select_donnie_gray.png` | 64 × 64 |
| `spr_char_select_raph` | `spr_char_select_raph.png` | 64 × 64 |
| `spr_char_select_raph_gray` | `spr_char_select_raph_gray.png` | 64 × 64 |
| `spr_char_select_badge_1p` | `spr_char_select_badge_1p.png` | 24 × 25 |
| `spr_char_select_badge_2p` | `spr_char_select_badge_2p.png` | 24 × 25 |

> The `_gray` sprites are the unselected (grayscale) portraits; the plain
> names are the colored (highlighted) versions. The badges are tight
> speech-bubble cutouts: only pixels in the NES sprite mask are opaque,
> including the intentional black interior; everything outside is transparent.
> Draw both at `(box_x, box_y − 6)`.

## 9. Import the character-select sounds

| Sound name | File | Trigger | Length |
|---|---|---|---|
| `bgm_char_select` | `bgm_char_select.wav` | music on room entry | 7.4544 s (exact 448-frame loop) |
| `snd_char_move` | `snd_char_move.wav` | D-pad moves highlight | 0.25 s |
| `snd_char_confirm` | `snd_char_confirm.wav` | A locks turtle | 0.40 s |

For `bgm_char_select`, tick **Loop** in the sound properties (the code
calls `sound_play` once on room entry). All three: **Volume = 1.0**,
**Preload** ticked.

## 10. Create the character-select object

Right-click **Objects → Create Object**, name it **`obj_char_select`**
(this replaces `obj_char_select_placeholder` — you can delete the
placeholder object, or leave it unused). Add:

| Event | Paste contents of |
|---|---|
| **Create** | `gms/char_select/obj_char_select_Create.gml` |
| **Step** | `gms/char_select/obj_char_select_Step.gml` |
| **Draw** | `gms/char_select/obj_char_select_Draw.gml` |

Leave the object's Sprite as `<no sprite>` — the Draw event renders
everything itself.

Quick summary:

- `Create`: disables interpolation, sets the four box positions, starts
  P1 on Leonardo (and P2 on Michelangelo in 2P mode), starts the music.
- `Step`: D-pad (arrows or WASD) moves the highlight in the 2×2 grid
  with wrap-around and plays `snd_char_move`; `Z`/`X`/`Space`/`Enter`
  plays `snd_char_confirm` and locks. In 2P mode P1 locks first, then
  P2 moves and locks. `Esc`/`Backspace` returns to the title.
- `Draw`: header at `(56,25)`, gold frames at `(40,40)`, `(136,40)`,
  `(40,136)`, `(136,136)`, colored/gray portraits inside, and blinking
  `1P`/`2P` badges (18 frames on, 18 off).

## 11. Create the stage-intro placeholder room

The character-select screen now leads to a third room (the real Stage 1
intro is the next milestone):

1. **Objects → Create Object** → **`obj_stage_placeholder`**, paste the
   three `obj_stage_placeholder_*.gml` files from `gms/stage_intro/`.
2. **Rooms → Create Room** → **`rm_stage_intro`**, 256×240, black
   background, same scaling as the other rooms. Place
   `obj_stage_placeholder` at `(0,0)`.
3. Room order: `rm_title`, `rm_char_select`, `rm_stage_intro`.
4. In `rm_char_select`, **remove** `obj_char_select_placeholder` and
   place **`obj_char_select`** at `(0,0)` instead.

## 12. Test

Press **F5**:

- Title → confirm → character select with music playing.
- D-pad moves the colored highlight (with wrap); `snd_char_move` plays.
- `Z`/`X`/`Space`/`Enter` plays `snd_char_confirm`, blanks the portrait,
  and goes to the stage placeholder showing the chosen turtle numbers.
- In 2P mode: P1 picks, locks, then P2 picks and locks.
- `Esc` returns to the title from either screen.

## Checklist (Milestone 2)

- [ ] 12 sprites imported with origin `(0,0)`, exact names
- [ ] `bgm_char_select` (Loop ticked), `snd_char_move`, `snd_char_confirm` imported
- [ ] `obj_char_select` with Create / Step / Draw code pasted
- [ ] `rm_char_select` uses `obj_char_select` (placeholder removed)
- [ ] `obj_stage_placeholder` + `rm_stage_intro` created, room order set
- [ ] F5 run: music, highlight movement, badges, 1P and 2P flows all work

---

# Milestone 3 — Scene 1 intro, typewriter text, and audio

The real intro replaces `obj_stage_placeholder` in `rm_stage_intro`. It uses
the graphics and the frame-aligned intro audio mix below.

## 13. Import the Scene 1 graphics

Import these files from `assets/graphics/stage_intro/`:

| Sprite name | File | Import settings |
|---|---|---|
| `spr_stage1_city_0` … `spr_stage1_city_3` | `spr_stage1_city_0.png` … `_3.png` | one 2048×1920 image per sprite |
| `spr_stage1_rooftop_0` … `spr_stage1_rooftop_3` | `spr_stage1_rooftop_0.png` … `_3.png` | one 2048×1920 image per sprite |
| `spr_stage1_font` | `spr_stage1_font.png` | one 144×24 sprite; transparent |

For each **cutscene sheet**:

1. Set origin `(0,0)` and leave **Transparent** unticked: the black pixels
   are part of the full-screen picture.
2. Import the PNG as **one image**, not as 64 separate sub-images. The Draw
   event uses `draw_sprite_part` to select each 256×240 cell in row-major
   order.
3. Disable interpolation/smoothing.

For `spr_stage1_font`, use origin `(0,0)`, **Transparent** ticked, and one
sub-image. Its 18 columns are indexed by `FONT_CHARS` in the Create event;
its three rows are dark gray, light gray, and white. The Draw event samples
8×8 cells with `draw_sprite_part`. It also recognizes 54 row-major 8×8
sub-images, 18 8×24 column sub-images, or 3 144×8 row sub-images; an
unrecognized layout uses a visible GMS-font fallback rather than leaving the
text phase blank.

## 14. Import the Scene 1 audio

Import `assets/audio/stage_intro/snd_stage1_intro.wav` as a sound named
**`snd_stage1_intro`**. The intro Create event uses the new audio API:

```gml
audio_play_sound(snd_stage1_intro, 100, false);
```

Enable **Use New Audio Engine** in **Global Game Settings → General** if it is
not already enabled. Leave **Loop** unticked: the WAV is a one-shot mix with
the measured leading silence, intro music/SFX, and no gameplay audio. The
intro sound is independent of the character-select music track.

## 15. Create the intro object and room

Create **`obj_stage_intro`** and paste:

| Event | File |
|---|---|
| **Create** | `gms/stage_intro/obj_stage_intro_Create.gml` |
| **Step** | `gms/stage_intro/obj_stage_intro_Step.gml` |
| **Draw** | `gms/stage_intro/obj_stage_intro_Draw.gml` |

In `rm_stage_intro`, remove `obj_stage_placeholder` and place
`obj_stage_intro` at `(0,0)`. Keep the room at 256×240 with a black
background and the same scaling as the other rooms. Set the room **Speed** to
**60** as well; the Create event assigns `room_speed = 60`. Do not leave the
GMS default of 30 if you want the measured NES frame timing.

The intro timer starts at the first city frame, which is character-select
A+139:

| Intro frame | ROM result |
|---|---|
| 0–246 | City cutscene (247 frames) |
| 247–250 | Black (4 frames) |
| 251–502 | Rooftop cutscene (252 frames) |
| 503–541 | Black (39 frames) |
| 542–749 | Typewriter text and fade (208 frames) |
| 750–818 | Black (69 frames) |
| 819 | Gameplay begins in the ROM |

The text is `SCENE 1`, `FIRE! WE GOTTA GET`, and `APRIL OUT !!`. Each glyph
uses the measured onset table in the Create event, appears dark gray for
three frames, light gray for three frames, then white. The completed text
fades to light gray and dark gray before the final blackout.

At frame 819 this object intentionally remains black: gameplay and its HUD
are a separate milestone. `Esc`/`Backspace` returns to the title for testing.

## 16. Test

- Run the title → character select → Scene 1 intro flow.
- Check both cutscene animations, all three typed lines, their color fades,
  the final blackout, and the intro music/SFX.
- Confirm the intro sound starts with the city scene, remains silent during
  the measured leading gap, and ends before gameplay audio begins.
- Text should be visible during intro frames 542–749. Frames 750–818 are the
  intentional final blackout after the text fade; they are not the typing phase.
- The 1P capture and sampled 2P key frames share the same cutscene/text
  artwork; selection-specific gameplay and the two-player HUD are not included here.
- Existing title and character-select audio files were not changed.

## Checklist (Milestone 3)

- [ ] 8 cutscene sheets imported as single 2048×1920 images with origin `(0,0)`
- [ ] `spr_stage1_font` imported as one transparent 144×24 sprite
- [ ] `snd_stage1_intro` imported with Loop unticked; new audio engine enabled
- [ ] `obj_stage_intro` Create / Step / Draw events pasted
- [ ] `rm_stage_intro` uses `obj_stage_intro`, black background, 60 Hz
- [ ] F5 run: both cutscenes, typewriter text, fades, final blackout, and intro audio
- [ ] Gameplay transition left for the gameplay milestone

---

# Milestone 4 — Scene 1 first 256×240 gameplay screen

This milestone replaces the old generic platform prototype with assets and
controls for **one fixed first gameplay screen**. It does not start the next
screen, implement scrolling, or connect the intro to gameplay automatically.
The original-ROM measurements and remaining limitations are recorded in
`docs/SCENE1_ORIGINAL_VERIFICATION.md`.

## 22. Import the first-screen graphics

Import these files from `assets/graphics/stage1_gameplay/`:

| Sprite name | File | Import settings |
|---|---|---|
| `bg_stage1_screen1_0` | `bg_stage1_screen1_0.png` | one 256×240 image; origin `(0,0)`; Transparent unticked |
| `bg_stage1_screen1_1` | `bg_stage1_screen1_1.png` | one 256×240 image; origin `(0,0)`; Transparent unticked |
| `bg_stage1_screen1_2` | `bg_stage1_screen1_2.png` | one 256×240 image; origin `(0,0)`; Transparent unticked |
| `spr_stage1_leo_right` | `spr_stage1_leo_right.png` | one 880×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_leo_left` | `spr_stage1_leo_left.png` | one 880×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_leo_moves_right` | `spr_stage1_leo_moves_right.png` | one 768×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_leo_moves_left` | `spr_stage1_leo_moves_left.png` | one 768×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_enemy_right` | `spr_stage1_enemy_right.png` | one 960×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_enemy_left` | `spr_stage1_enemy_left.png` | one 960×80 transparent image; origin `(0,0)`; interpolation off |
| `spr_stage1_leo_states_left` | `spr_stage1_leo_states_left.png` | one 240×80 transparent image; origin `(0,0)`; interpolation off |

Import each original atlas as **one image**, not as 11 automatically sliced
sub-images. Import each moves atlas as one 768×80 image, not as six sliced
sub-images. The Draw event samples eleven 80×80 original cells and six 128×80
moves cells explicitly. Their anchors are `(40,64)` and `(64,64)`, respectively.
The enemy Draw event samples twelve 80×80 cells with anchor `(40,63)`.
`manifest.json` records the original source frames and measured offsets;
`moves_manifest.json` records the special/kick source frames and offsets;
`enemy_manifest.json` records both directional enemy sets, source frames,
part ownership, anchors, and pixel-validation totals. `player_states_manifest.json`
records the three left-facing hold/hit cells and their pixel validation. The
state sheet is sampled as three 80×80 cells with anchor `(40,64)` for the
left-facing player hurt/knockback response; right-facing hurt uses the original
atlas because no right-facing state capture is claimed. `palette_nes.txt` is
extraction reference data, not a GMS resource.

The three background plates have identical HUD and room pixels through y=189.
Only the foreground fire changes. Each plate is displayed for eight frames,
for a 24-frame fire cycle.

## 23. Create the first-screen objects

### `obj_stage1_player`

Create an object with **no sprite** and paste:

| Event in GMS | Paste contents of |
|---|---|
| **Create** | `gms/stage1/obj_stage1_player_Create.gml` |
| **Step** | `gms/stage1/obj_stage1_player_Step.gml` |
| **Draw** | `gms/stage1/obj_stage1_player_Draw.gml` |

### `obj_stage1_enemy`

Create an object with **no sprite** and paste:

| Event in GMS | Paste contents of |
|---|---|
| **Create** | `gms/stage1/obj_stage1_enemy_Create.gml` |
| **Step** | `gms/stage1/obj_stage1_enemy_Step.gml` |
| **Draw** | `gms/stage1/obj_stage1_enemy_Draw.gml` |

This is the standalone soldier prototype: directional walk/jump/attack art,
four HP, a short player-hit check, hurt knockback, and the traced death stages.
Its chase/attack behavior and both hit checks are intentionally simplified. The
enemy queues one damage point for the player in a standalone hit window; the
player has an approximate hurt/knockback response. It does not implement the
ROM's complete AI, collision rules, or exact recovery physics.

### `obj_stage1_test`

Create a second object with **no sprite** and paste:

| Event in GMS | Paste contents of |
|---|---|
| **Create** | `gms/stage1/obj_stage1_test_Create.gml` |
| **Step** | `gms/stage1/obj_stage1_test_Step.gml` |
| **Draw** | `gms/stage1/obj_stage1_test_Draw.gml` |

The test controller creates both player instances and one enemy instance
itself. **Do not place `obj_stage1_player` or `obj_stage1_enemy` instances
manually in the test room.** Its Create event also initializes the fixed-screen
bounds, fire timer, and enemy AI target.

## 24. Create the standalone first-screen room

1. **Rooms → Create Room** and name it **`rm_stage1_test`**.
2. Set **Width = 256**, **Height = 240**, **Speed = 60**, and use a black
   background color with the same scaling/views setup as the other rooms.
3. Place only **`obj_stage1_test`** at `(0,0)`.
4. For a standalone F5 test, temporarily make `rm_stage1_test` the first room
   in the room order. Restore `rm_title` as the first room when returning to
   the normal title flow.
5. Do **not** connect `rm_stage_intro` to this room. The intro remains a
   separate room and keeps its existing timeline and audio.

`Esc` or `Backspace` in the test room returns to `rm_title` for testing.

## 25. First-screen controls

| Input | Action |
|---|---|
| P1: arrow keys | Move left/right and through the depth plane |
| P1: `Z` | Jump (NES A semantics) |
| P1: `X` | Normal ground attack (NES B semantics) |
| P1: `Z + X` together | Special attack; near-simultaneous presses in either order are accepted during the combo window |
| P1: `Z`, then `X` + direction while airborne | Delayed jump kick; left/right selects its direction |
| P2: `A` / `D`, `W` / `S` | Move left/right and through the depth plane |
| P2: `Q` / `E` | Jump / normal attack |
| P2: `Q + E` together | Special attack |
| P2: `Q`, then `E` + direction while airborne | Delayed jump kick |
| `F1` | Toggle 1P/2P test mode |
| `F2` | Reset both player anchors and the enemy |
| `F3` | Toggle the prototype enemy on/off |
| `Esc` / `Backspace` | Return to `rm_title` |

Up/down is depth movement, not another jump control. The normal attack is a
separate non-jumping action. A later airborne B press without a direction also
retains the original delayed-kick path. The second player instance is a
test-mode scaffold, not a completed second-character selection system. The
enemy prototype can be hit by P1's normal attack; its own attack now queues one
point of player damage. Six accumulated damage points trigger the approximate
knockback response; `F2` restores HP, the accumulator, and both state machines.

## 26. Test

- Run `rm_stage1_test` by itself and verify that the first screen is exactly
  256×240 and that the HUD, walls, floor, and fire are visible.
- Confirm the three fire plates cycle without changing the HUD or room.
- Move left/right and through the depth plane; verify that up/down does not
  trigger a jump.
- Press `Z` for P1 (or `Q` for P2) and verify the jump arc and landing.
- Press `X` for P1 (or `E` for P2) and verify the three normal-attack poses
  without a jump.
- Press `Z + X` together (or `Q + E`) and verify that the special starts rather
  than a jump or normal attack. Repeat with the buttons pressed one frame
  apart in either order.
- Jump, then press `X` + left/right after the combo window and verify the
  delayed kick and its direction.
- Test `F1`, `F2`, `F3`, and `Esc`/`Backspace`.
- Move P1 next to the enemy and press `X`; verify one hurt response per attack,
  four hits to death, the hurt pose, and all four death stages. Press `F2` to
  restore the enemy.
- Confirm that the enemy's own attack plays its poses and queues one point of
  player damage, that the player shows the hurt response, and that six accumulated
  damage points trigger knockback and reset the accumulator.
- Confirm that the intro timing/audio and the existing title and
  character-select flow were not changed.

**Validation status:** the gameplay and enemy extraction checks passed their
selected source pixel checks, and static asset/GML checks passed. A live
GameMaker Studio 1.4.1760 F5 test is still required. Full ROM
enemy AI, complete combat/collision behavior, exact player recovery/knockback,
dynamic HUD values, screen audio, scrolling, and later screens remain separate
work.

## Checklist (Milestone 4 — first screen only)

- [ ] Three 256×240 background plates imported with origin `(0,0)`
- [ ] Two 880×80 Leonardo atlases imported as single transparent images
- [ ] Two 768×80 special/kick atlases imported as single transparent images
- [ ] Two 960×80 enemy atlases imported as single transparent images
- [ ] `obj_stage1_player` Create / Step / Draw events pasted
- [ ] `obj_stage1_enemy` Create / Step / Draw events pasted
- [ ] `obj_stage1_test` Create / Step / Draw events pasted
- [ ] `rm_stage1_test` is 256×240 at 60 Hz and contains only the test controller
- [ ] F5 covers depth movement, jump, normal attack, simultaneous special, delayed jump kick, fire animation, enemy/player hurt and knockback, reset, and exit
- [ ] No later-screen, scrolling, full-ROM enemy-AI, or automatic-intro work is claimed
