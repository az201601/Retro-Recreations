# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [x] **Step 1:** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [ ] **Step 2 (current):** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
- [ ] **Step 3:** Audio & verified seamless looping (all 20 WAVs, 4 looping tracks, Stage 1 music transitions)
- [ ] **Step 4:** Vic Viper player ship movement, banking, and thruster
- [ ] **Step 5:** Terrain collision, death/respawn, checkpoints, and Game Over
- [ ] **Step 6:** Player shooting, weapons (Normal / Double / Laser / Missile), and Options
- [ ] **Step 7:** Power-up capsules, power-up gauge, Shield (`?`), and Konami code
- [ ] **Step 8:** Basic air enemies, spawner, explosions, score, and bonus popups
- [ ] **Step 9:** Ground enemies (Ducker, Dee-01 Turret, Hatch + Rush) & enemy bullets
- [ ] **Step 10:** Twin volcanoes eruption sequence (`$0C00`)
- [ ] **Step 11:** Big Core boss fight (`$0D00`) & Stage 1 Clear (`$0E00`)

---

## Step 1 — Project Setup & Scrolling Stage 1 Map *(Done)*

1. **Project & Graphics:** New GML project; in **Global Game Settings → Windows → Graphics**, uncheck **Interpolate colors between pixels** and ensure **Texture Page Size** ≥ `2048 × 2048`.
2. **4 Backgrounds** (`assets/maps/stage1_playfield_chunks/`, **Tile Set** and **Transparent** unchecked): `bg_stage1_part0`, `bg_stage1_part1`, `bg_stage1_trees_part0`, `bg_stage1_trees_part1`.
3. **2 Objects** (`<no sprite>`, Visible, not Solid/Persistent): `obj_game` (Depth `100`: `Create`, `Step`, `Draw`) and `obj_fg_trees` (Depth `-8`: `Create`, `Draw`).
4. **1 Room:** `rm_stage1` (`256 × 240`, Speed `60`, black BG, View 0 enabled/visible `256 × 240` → Port `768 × 720`, one `obj_game` at `(0, 0)`).

---

## Step 2 — Bottom HUD Bar & Pause

*(Only add/update the items below — leave the Step 1 backgrounds, `obj_fg_trees`, and `obj_game`'s `Create`/`Step`/`Draw` events untouched.)*

### 1. Import 7 HUD Sprites (`Sprites`)

Import all 7 PNGs from `assets/sprites/hud/`:
- **Do NOT check "Remove Background"** — alpha is already baked in, and the gauge boxes contain opaque black lettering/borders.
- **Origin:** Leave at default **`(0, 0)`** for all 7 sprites.
- **For `*_stripN.png` files:** Drag onto **Sprites** (or **Edit Sprite → File → Create from Strip** with `Number of images = N`, `Images per row = N`, `Image width = W`, `Image height = H`, offsets `0`).

| GMS Name | File | Frames | Frame Size (`W × H`) | Origin |
| --- | --- | ---: | --- | --- |
| `spr_hud_gauge_blue` | `assets/sprites/hud/spr_hud_gauge_blue_strip7.png` | 7 | `32 × 8` | `(0, 0)` |
| `spr_hud_gauge_orange` | `assets/sprites/hud/spr_hud_gauge_orange_strip7.png` | 7 | `32 × 8` | `(0, 0)` |
| `spr_hud_life_icon` | `assets/sprites/hud/spr_hud_life_icon.png` | 1 | `8 × 8` | `(0, 0)` |
| `spr_hud_digits` | `assets/sprites/hud/spr_hud_digits_strip10.png` | 10 | `8 × 8` | `(0, 0)` |
| `spr_hud_1p` | `assets/sprites/hud/spr_hud_1p.png` | 1 | `16 × 8` | `(0, 0)` |
| `spr_hud_hi` | `assets/sprites/hud/spr_hud_hi.png` | 1 | `16 × 8` | `(0, 0)` |
| `spr_hud_gameover` | `assets/sprites/hud/spr_hud_gameover.png` | 1 | `104 × 8` | `(0, 0)` |

### 2. Add 1 New Script & Update 3 Scripts (`Scripts`)

- **New:** `scr_draw_hud` (`gml/scripts/scr_draw_hud.gml`)
- **Replace contents:**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_init_game` (`gml/scripts/scr_init_game.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 3. Add 1 Event to `obj_game`

- Open `obj_game` → **Add Event → Draw → Draw GUI** → **Execute a piece of code**, and paste `gml/objects/obj_game/Draw_GUI.gml`.

### Step 2 Test Checklist (press **F5**)

- Bottom black strip (`y = 209..239`) shows the crisp NES HUD:
  - Top row (`y = 212`): 6 blue boxes — `SPEED UP`, `MISSILE`, `DOUBLE`, `LASER`, `OPTION`, `?` — centered cleanly.
  - Bottom row (`y = 220`): blue life icon, `3`, `1P`, `0000000`, `HI`, `0050000`.
- **Enter** freezes scrolling (NES *Gradius* displays no `PAUSED` text; the pause chime `$3B` is added in Step 3). Press **Enter** again to resume.
- **1** *(temporary test key)* cycles the orange highlight box across all 6 slots and adds `+500` to `1P` score each press (verifies `spr_hud_gauge_orange` and `spr_hud_digits`).
- **2** *(temporary test key)* toggles the `1P  GAME OVER` banner in place of the power-up bar (verifies `spr_hud_gameover`).
- **F1** cycles 1×–4× and the HUD stays sharp and properly aligned at every scale.
- **R** resets scroll, pause state, cursor, and score back to start (`HI` remains `0050000`).
