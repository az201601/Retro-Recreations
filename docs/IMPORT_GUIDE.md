# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [x] **Step 1:** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [x] **Step 2:** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
- [x] **Step 3:** Audio & verified seamless looping (4 looping tracks, ROM fade-outs, pause chime, Stage 1 music transitions)
- [ ] **Step 4 (current):** Vic Viper player ship movement, banking, and thruster
- [ ] **Step 5:** Terrain collision, death/respawn, checkpoints, and Game Over
- [ ] **Step 6:** Player shooting, weapons (Normal / Double / Laser / Missile), and Options
- [ ] **Step 7:** Power-up capsules, power-up gauge, Shield (`?`), and Konami code
- [ ] **Step 8:** Basic air enemies, spawner, explosions, score, and bonus popups
- [ ] **Step 9:** Ground enemies (Ducker, Dee-01 Turret, Hatch + Rush) & enemy bullets
- [ ] **Step 10:** Twin volcanoes eruption sequence (`$0C00`)
- [ ] **Step 11:** Big Core boss fight (`$0D00`) & Stage 1 Clear (`$0E00`)

---

## Completed Steps (Summary)

- **Step 1:** 4 backgrounds (`bg_stage1_part0/1`, `bg_stage1_trees_part0/1`), `obj_game` (`Create`, `Step`, `Draw`), `obj_fg_trees` (`Create`, `Draw`), room `rm_stage1` (`256×240`, Speed `60`, View 0 `256×240` → Port `768×720`, one `obj_game` at `(0, 0)`).
- **Step 2:** 7 HUD sprites from `assets/sprites/hud/` (`spr_hud_gauge_blue`, `spr_hud_gauge_orange`, `spr_hud_life_icon`, `spr_hud_digits`, `spr_hud_1p`, `spr_hud_hi`, `spr_hud_gameover`, all origin `(0, 0)`, Remove Background unchecked), `scr_draw_hud`, and `obj_game` → `Draw GUI`.
- **Step 3:** 5 sounds from `assets/audio/` (`snd_bgm_stage_intro`, `snd_bgm_stage1`, `snd_bgm_boss`, `snd_sfx_volcano_rumble`, `snd_sfx_pause` — **Uncompressed - Not Streamed**, Mono, 44100 Hz, 16 Bit, New Audio Engine), `scr_play_bgm`, `scr_fx_step`, and `obj_game` → `Other → Game End`.

---

## Step 4 — Vic Viper Movement, Banking & Thruster

*(Only add/update the items below — leave all Step 1–3 backgrounds, HUD sprites, sounds, `scr_draw_hud`, `scr_play_bgm`, `scr_fx_step`, `obj_fg_trees`, and `obj_game`'s `Step`/`Draw`/`Draw GUI`/`Game End` events untouched.)*

### 1. Import 1 Sprite (`Sprites`)

Import this RGBA PNG strip from `assets/sprites/player/` (**exact case-sensitive name**, **Remove Background** unchecked):
- In GMS 1.4, **Load Sprite** automatically splits `_strip3.png` into 3 subimages (or use **Edit Sprite → File → Create from Strip** with `Number of images = 3`, `Images per row = 3`, `Image width = 26`, `Image height = 13`).
- The red/orange/white thruster flame (NES tile `$DF`, attr `$23`) is baked directly into all 3 frames from the ROM metasprites (`$01` = neutral, `$02` = bank down, `$03` = bank up).
- Set Origin `X = 10, Y = 0` (also enforced automatically at startup by `scr_apply_sprite_offsets()`, so future sprites with negative offsets stay exact too).

| GMS Name | File | Frames | Frame Size | Origin `(X, Y)` |
| --- | --- | ---: | :---: | :---: |
| `spr_vic_viper` | `assets/sprites/player/spr_vic_viper_strip3.png` | 3 | `26×13` | `(10, 0)` |

### 2. Add 1 New Object (`Objects`)

- Create **`obj_player`** (`Depth = 0`, `Visible = true`, `Solid = false`, `Persistent = false`). Assigning `Sprite = spr_vic_viper` is optional (its `Draw` event draws `bank_frame` manually).
- **Do NOT place `obj_player` in `rm_stage1`** — `scr_init_game()` spawns it automatically at `(80, 96)`.
- Add **2 events** (each using **Execute a piece of code**):
  - **Create** ← `gml/objects/obj_player/Create.gml`
  - **Draw** ← `gml/objects/obj_player/Draw.gml`

### 3. Add 2 New Scripts & Replace 3 Scripts (`Scripts`)

- **New:**
  - `scr_apply_sprite_offsets` (`gml/scripts/scr_apply_sprite_offsets.gml`)
  - `scr_player_step` (`gml/scripts/scr_player_step.gml`)
- **Replace contents:**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_init_game` (`gml/scripts/scr_init_game.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 4. Update 1 Event on `obj_game`

- Open `obj_game` → **Create** and replace its code with `gml/objects/obj_game/Create.gml` *(adds `scr_apply_sprite_offsets();` right after `scr_constants();`)*.

### Step 4 Test Checklist (press **F5**)

- Vic Viper spawns at `(80, 96)` with its red/orange/white rear thruster visible and crisp pixels (no blur or half-pixel shimmer).
- Move with **Arrow keys** or **WASD** (8-way; X and Y move independently with no diagonal normalization, starting at `1.0 px/f`).
- Hold **Up** or **Down**: after the 8-frame tilt delay, the ship banks up/down; releasing returns to level flight.
- Confirm screen clamp bounds: stops cleanly inside the edges (`x ∈ [16, 240]`, `y ∈ [16, 192]`) and never overlaps the bottom HUD bar.
- Once terrain appears (`scroll_x >= 1024`), fly down across the green foreground trees — Vic Viper should pass **behind** the green trees (`obj_player` depth `0` vs `obj_fg_trees` depth `-8`). *(Terrain collision is added in Step 5, so you can pass through rock for now.)*
- Tap top-row **`4`** *(temporary Step 4 helper — replaces Step 3's `3` key and will be removed in Step 5)*: cycles `speed_lvl` `0..14` (`1.0` up to the ROM cap `8.0 px/f` in `0.5 px/f` steps, then wraps back to `1.0 px/f`).
- Press **Enter** to pause/resume: ship freezes mid-flight/mid-bank and music pauses cleanly.
- Press **R** to restart: ship returns to `(80, 96)` at `1.0 px/f` with intro music from `0`.
- Hold **Tab** to scroll to the boss arena (`3328`): volcano rumble stops, scrolling freezes at the arena, you can still fly freely, and *Aircraft Carrier* (`snd_bgm_boss`) keeps looping seamlessly (`7.69 s → 1.30 s`) instead of switching back to the intro (it will stay held there until Big Core is added and defeated in Step 11).
