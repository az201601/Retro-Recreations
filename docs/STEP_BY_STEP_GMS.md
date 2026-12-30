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
