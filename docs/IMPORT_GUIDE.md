# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [ ] **Step 1 (current):** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [ ] **Step 2:** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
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

## Step 1 — Project Setup & Scrolling Stage 1 Map

### 1. Create the Project & Global Settings

1. In GMS 1.4.1760, choose **New → GameMaker Language Project** and save it.
2. Open **Global Game Settings → Windows → Graphics** (or your target platform):
   - Uncheck **Interpolate colors between pixels** (keeps crisp nearest-neighbor NES pixels).
   - Confirm **Texture Page Size** is at least **2048 × 2048** (default). All background chunks are `≤ 2048 px` wide.
   - Optionally check **Allow the player to resize the game window** (with **Keep aspect ratio**).

### 2. Import 4 Backgrounds (`Backgrounds`)

Import from `assets/maps/stage1_playfield_chunks/` (leave **Tile Set** unchecked and **Transparent** unchecked — alpha is already baked into the PNGs):

| GMS Name | File | Dimensions |
| --- | --- | --- |
| `bg_stage1_part0` | `assets/maps/stage1_playfield_chunks/bg_stage1_part0.png` | `2048 × 209` |
| `bg_stage1_part1` | `assets/maps/stage1_playfield_chunks/bg_stage1_part1.png` | `1792 × 209` |
| `bg_stage1_trees_part0` | `assets/maps/stage1_playfield_chunks/bg_stage1_trees_part0.png` | `2048 × 209` |
| `bg_stage1_trees_part1` | `assets/maps/stage1_playfield_chunks/bg_stage1_trees_part1.png` | `1792 × 209` |

*(You do not need to import any sprites or sounds yet in Step 1.)*

### 3. Add 3 Scripts (`Scripts`)

Create each script using the filename without `.gml` and paste its contents from `gml/scripts/`:

- `scr_constants` (`gml/scripts/scr_constants.gml`)
- `scr_init_game` (`gml/scripts/scr_init_game.gml`)
- `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 4. Create 2 Objects (`Objects`)

Create each with **Sprite = `<no sprite>`**, **Visible = checked**, **Solid = unchecked**, **Persistent = unchecked**, and paste each event into an **Execute a piece of code** action:

| Object | Depth | Events (`gml/objects/<object>/`) |
| --- | ---: | --- |
| `obj_game` | `100` | `Create` (`Create.gml`), `Step → Step` (`Step.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_fg_trees` | `-8` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |

### 5. Create the Room (`Rooms`) & Run

1. Create one room named `rm_stage1`:
   - **Settings:** Width `256`, Height `240`, Speed `60`.
   - **Backgrounds:** Background color = Black (`#000000`), check **Draw background color**.
   - **Views:** Check **Enable the use of Views**, check **Visible when room starts** for **View 0**, set View in room `W = 256, H = 240`, Port on screen `W = 768, H = 720`.
   - **Objects:** Place **one** instance of `obj_game` at `(0, 0)`. (`obj_fg_trees` is spawned automatically.)
2. Press **F5** (Run).

### Step 1 Test Checklist

- Window opens at `768×720` (3× crisp NES pixels, no blurry filtering) with a black 31 px strip at the bottom (`y = 209..239`, reserved for the HUD in Step 2).
- **F1** cycles the window scale cleanly between 1×, 2×, 3×, and 4×.
- Map scrolls smoothly left at `0.5 px/frame` (starfield → Stage 1 terrain → twin volcanoes → Big Core arena).
- Hold **Tab** *(temporary Step 1 fast-forward helper)* to verify:
  - No seam, gap, or glitch when crossing the `2048 px` chunk boundary (about halfway through the stage).
  - Scrolling stops cleanly on the black boss area at the end (`scroll_x = 3584`) with no wrap or edge tear.
- Press **R** to reset cleanly back to the start of the stage.
