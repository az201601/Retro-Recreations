# Black screen troubleshooting (GMS 1.4.1760)

The extracted PNGs and GML are verified good (8-bit PNG, exact NES palette, pure
ASCII GMS 1.4 code). A completely black screen is almost always the **view /
window setup** in the room. Work through these checks in order — each one isolates
a different layer.

---

## Check 0 — Is `rm_title` actually the first room?

In the Resource tree, open **Rooms**, right-click → **Set Room Order** (or the
little up/down arrows). `rm_title` must be at the **top** of the list. A black
screen with no text is also what `rm_char_select` looks like if you forgot to
place `obj_char_select_placeholder` in it.

---

## Check 1 — Zero-code sanity test (30 seconds)

**Important: disable views FIRST.** If views are enabled but broken, they also
hide background layers — that is why a background alone can still look black.

1. Open **`rm_title`** → **Views** tab → **untick "Enable the use of Views"**.
2. In **Global Game Settings → Windows → Scaling**, temporarily set
   **Scale = 1x** (or "Use Defaults") to remove scaling from the equation.
3. Open **Resources → Backgrounds → Create Background**, name it
   `bg_title_clean`, click **Import**, pick
   `assets/graphics/title/bg_title_clean.png`. Make sure its preview shows the
   logo (not a solid black rectangle).
4. Open **`rm_title`** → **Background Layers** panel → **Add Background Layer**.
   In the layer's properties set **Background = `bg_title_clean`** and tick
   **"Visible when room starts"**.
5. Run (F5).

| Result | Meaning |
|---|---|
| You see the TMNT II logo + menu | PNGs and room are fine → the problem is `obj_title` / code or compile errors → go to Check 3 |
| Still completely black | Not an asset problem → go to Check 1b |

Remove the background afterwards if you want the code-driven menu.

---

## Check 1b — Compile errors and bare-minimum runner test

**Look at the Output / Compile window** (bottom of GMS 1.4, or `Window → Output`).
In GMS 1.4, when a script fails to compile the runner still opens — as a
**black window** — while the errors sit in the compiler panel. Common ones here:

- `Undeclared variable LOGO_X` / `LOGO_Y` → `obj_title`'s **Create** event was
  not pasted.
- `Unknown function or script room_goto` / `Undeclared room rm_char_select` →
  the second room isn't named exactly `rm_char_select`.
- `Undefined sprite spr_title_logo` → sprite name mismatch or import failed.

Fix any red lines first, then re-run.

If there are **no errors at all** and it is still black, test whether GMS 1.4
itself can display anything:

1. `File → New Project` (fresh, empty project).
2. The default room has no views. Create any object with a **Draw** event:
   ```
   draw_set_color(c_red);
   draw_rectangle(0, 0, 200, 150, false);
   draw_set_color(c_white);
   draw_text(20, 20, "HELLO");
   ```
3. Place it in the room and press F5.

- **Red rectangle + HELLO appears** → GMS works; the problem is specific to
  your TMNT project's room order / scaling / views → recheck Check 0 and Check 2.
- **Still black** → GMS 1.4 runner / display / graphics-driver issue on this
  machine (try running the `.exe` directly outside GMS, or switch the runner
  from OpenGL to Direct3D in Global Game Settings → Windows → Graphics).

---

## Check 2 — The simplest, foolproof room setup (RECOMMENDED)

**Disable views entirely** and let GMS scale the window via Global Game Settings.
This removes every view-related black-screen trap:

1. Open **`rm_title`** → **Views** tab → **untick "Enable the use of Views"**.
2. Room Properties: **Width = 256**, **Height = 240**, **Draw Background Color**
   ticked, background colour = **black**.
3. Place **`obj_title`** at `(0, 0)`.
4. Do the same for `rm_char_select` (no views, 256×240).
5. Open **Global Game Settings** (the wrench / gear icon) → **Windows** tab →
   **Scaling** → set **Scale = 3x** (or "Fullscreen" with "Keep aspect ratio"
   if you prefer). Click OK.
6. Run (F5).

You should now see the title at 3× integer scale (768×720) with crisp pixels.

### If you want to keep the View 0 setup instead

The #1 cause of a black screen with views enabled in GMS 1.4 is
**"Enable the use of Views" ticked, but View 0's "Visible when room starts"
unticked** (or view W/H left at `0`). Double-check **all** of these:

- [ ] "Enable the use of Views" **ticked**
- [ ] View 0 → "Visible when room starts" **ticked**
- [ ] View in room: X=0, Y=0, **W=256, H=240** (not 0, not blank)
- [ ] Port on screen: X=0, Y=0, **W=768, H=720** (not 0, not blank)
- [ ] "Follow object" **unticked** (no object following)
- [ ] Press **Enter** after typing each number so GMS commits it, then re-open
      the room to confirm the values stuck.

---

## Check 3 — Is obj_title's Draw event running?

1. Open **`obj_title`** → replace its **Draw** event contents with
   `gms/title/obj_title_debug_Draw.gml`.
2. Run (F5) and look at the **Output / Compile window** as well as the game.

| Result | Meaning |
|---|---|
| Red frame, "TITLE DRAW OK" and numbers appear | Draw works; paste back the normal `obj_title_Draw.gml` and check the sprite names/origins below |
| Nothing on screen, but `TITLE DRAW OK ...` prints in the Output window | Draw runs → it's a view/window issue → Check 2 |
| No debug message at all | `obj_title` is not in `rm_title`, or it has no Draw event, or you are running a different room |

---

## Check 4 — Sprite import traps

For each of the 4 sprites in the **Sprite Properties** window:

- Name is **exactly** `spr_title_logo`, `spr_title_menu_1turtle`,
  `spr_title_menu_2turtles`, `spr_title_cursor` (case-sensitive, no `.png`).
- **Origin X = 0, Origin Y = 0** (click the top-left origin button).
- **"Transparent"** is ticked (GMS 1.4 reads the PNG alpha; black is transparent).
- The sprite shows a single subimage **0** with the artwork visible in the
  preview pane. (If you clicked "New" instead of "Import", the sprite is blank.)

If the sprite names do not match, GMS 1.4 shows a compile error rather than a
black screen — so check the **Output / Compile window** for red error lines too.

---

## Quick reference: what the debug message tells you

Example of a **healthy** setup (with views):

```
TITLE DRAW OK room=256x240 view_enabled=1 view_visible0=1 v0=256x240 port0=768x720 app=768x720
```

- `view_visible0=0` → tick "Visible when room starts" (or disable views).
- `v0=0x0` or `port0=0x0` → view dimensions were not committed.
- `app=256x240` with `port0=768x720` → set Application Surface size in Global
  Game Settings → Windows → Scaling, or use the no-views setup above.
