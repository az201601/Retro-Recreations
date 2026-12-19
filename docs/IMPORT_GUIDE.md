# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [x] **Step 1:** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [x] **Step 2:** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
- [x] **Step 3:** Audio & verified seamless looping (4 looping tracks, ROM fade-outs, pause chime, Stage 1 music transitions)
- [x] **Step 4:** Vic Viper player ship movement, banking, and thruster
- [x] **Step 5:** Terrain collision, death/respawn, checkpoints, and Game Over
- [x] **Step 6:** Player shooting, weapons (Normal / Double / Laser / Missile), and Options
- [x] **Step 7:** Power-up capsules, power-up gauge, Shield (`?`), and Konami code *(confirmed working in GMS 1.4.1760)*
- [ ] **Step 8 (current):** Basic air enemies, spawner, explosions, score, and bonus popups
- [ ] **Step 9:** Ground enemies (Ducker, Dee-01 Turret, Hatch + Rush) & enemy bullets
- [ ] **Step 10:** Twin volcanoes eruption sequence (`$0C00`)
- [ ] **Step 11:** Big Core boss fight (`$0D00`) & Stage 1 Clear (`$0E00`)

---

## Completed Steps (Summary)

- **Step 1:** 4 backgrounds (`bg_stage1_part0/1`, `bg_stage1_trees_part0/1`), `obj_game` (`Create`, `Step`, `Draw`), `obj_fg_trees` (`Create`, `Draw`), room `rm_stage1` (`256×240`, Speed `60`, View 0 `256×240` → Port `768×720`, one `obj_game` at `(0, 0)`).
- **Step 2:** 7 HUD sprites from `assets/sprites/hud/` (`spr_hud_gauge_blue`, `spr_hud_gauge_orange`, `spr_hud_life_icon`, `spr_hud_digits`, `spr_hud_1p`, `spr_hud_hi`, `spr_hud_gameover`, all origin `(0, 0)`, Remove Background unchecked), `scr_draw_hud`, and `obj_game` → `Draw GUI`.
- **Step 3:** 5 sounds from `assets/audio/` (`snd_bgm_stage_intro`, `snd_bgm_stage1`, `snd_bgm_boss`, `snd_sfx_volcano_rumble`, `snd_sfx_pause` — **Uncompressed - Not Streamed**, Mono, 44100 Hz, 16 Bit, New Audio Engine), `scr_play_bgm`, `scr_fx_step`, and `obj_game` → `Other → Game End`.
- **Step 4:** `spr_vic_viper` (`assets/sprites/player/spr_vic_viper_strip3.png`, 3× `26×13`, origin `(10, 0)`), `obj_player` (`Create`, `Draw`, not placed in `rm_stage1`), `scr_apply_sprite_offsets`, `scr_player_step`.
- **Step 5:** `spr_player_death` (`assets/sprites/player/spr_player_death_strip4.png`, 4× `28×15`, origin `(6, 0)`), 2 one-shot sounds (`snd_sfx_player_death`, `snd_bgm_game_over`), `scr_stage1_collision_data`, `scr_tile_solid`, `scr_kill_player`, `scr_collisions_step`, `scr_init_checkpoint`.
- **Step 6:** 6 sprites from `assets/sprites/player/` (`spr_option`, `spr_shot`, `spr_double`, `spr_laser`, `spr_missile_fall`, `spr_missile_ground`), 2 one-shot sounds (`snd_sfx_shot`, `snd_sfx_laser`), `obj_player_shot` (`Create`, `Draw`, `Depth = -2`, not placed in `rm_stage1`), `scr_fire_player_weapon`.

---

## Step 7 — Power-Up Capsules, Gauge, Shield (`?`) & Konami Code

*(Only add/update the items below — leave all Step 1–6 backgrounds, sprites, sounds, `scr_draw_hud`, `scr_play_bgm`, `scr_stage1_collision_data`, `scr_tile_solid`, `scr_fire_player_weapon`, `obj_game`, `obj_fg_trees`, and `obj_player_shot` untouched.)*

### 1. Import 4 Sprites (`Sprites`)

Import these 4 RGBA PNG strips (**exact case-sensitive names**, **Remove Background** unchecked; each `_stripN` auto-splits on **Load Sprite**):
- **You do NOT need to type the negative origins manually** — `scr_apply_sprite_offsets()` applies all 12 exact ROM origins automatically at startup (listed below for reference only).

| GMS Name | File | Frames | Frame Size | Origin `(X, Y)` |
| --- | --- | ---: | :---: | :---: |
| `spr_shield_blue` | `assets/sprites/player/spr_shield_blue_strip4.png` | 4 | `8×16` | `(-15, 1)` |
| `spr_shield_red` | `assets/sprites/player/spr_shield_red_strip4.png` | 4 | `8×16` | `(-15, 1)` |
| `spr_capsule_red` | `assets/sprites/pickups/spr_capsule_red_strip3.png` | 3 | `16×14` | `(0, -1)` |
| `spr_capsule_blue` | `assets/sprites/pickups/spr_capsule_blue_strip3.png` | 3 | `16×14` | `(0, -1)` |

### 2. Import 4 Sounds (`Sounds`)

Import these 4 one-shot WAVs from `assets/audio/` (**exact case-sensitive names**, **Uncompressed - Not Streamed**, **Mono**, **44100 Hz**, **16 Bit**):

| GMS Name | File | Duration | Loops |
| --- | --- | ---: | :---: |
| `snd_sfx_capsule_red` | `assets/audio/sfx_capsule_red.wav` | 0.706 s | No |
| `snd_sfx_capsule_blue` | `assets/audio/sfx_capsule_blue.wav` | 1.031 s | No |
| `snd_sfx_powerup` | `assets/audio/sfx_powerup.wav` | 0.802 s | No |
| `snd_sfx_bonus_1up` | `assets/audio/sfx_bonus_1up.wav` | 1.328 s | No |

*(7 one-shot WAVs remain in `assets/audio/` for Steps 8–11. In the NES ROM, Shield bullet-absorbs are silent; enemy body hits play the destroyed enemy's explosion SFX in Step 8, and `snd_sfx_metal_hit` is for shots hitting armored hulls in later steps.)*

### 3. Add 1 New Object (`Objects`)

- Create **`obj_capsule`** (`Depth = -14`, `Visible = true`, `Solid = false`, `Persistent = false`; no sprite needed — `Draw` selects red or blue).
- **Do NOT place `obj_capsule` in `rm_stage1`** — spawned automatically by `scr_spawn_capsule()`.
- Add **2 events** (each using **Execute a piece of code**):
  - **Create** ← `gml/objects/obj_capsule/Create.gml`
  - **Draw** ← `gml/objects/obj_capsule/Draw.gml`

### 4. Add 5 New Scripts & Replace 9 Scripts (`Scripts`)

- **New (5):**
  - `scr_add_score` (`gml/scripts/scr_add_score.gml`)
  - `scr_spawn_capsule` (`gml/scripts/scr_spawn_capsule.gml`)
  - `scr_powerup_advance` (`gml/scripts/scr_powerup_advance.gml`)
  - `scr_powerup_activate` (`gml/scripts/scr_powerup_activate.gml`)
  - `scr_update_rank` (`gml/scripts/scr_update_rank.gml`)
- **Replace contents (9):**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_apply_sprite_offsets` (`gml/scripts/scr_apply_sprite_offsets.gml`)
  - `scr_init_game` (`gml/scripts/scr_init_game.gml`)
  - `scr_init_checkpoint` (`gml/scripts/scr_init_checkpoint.gml`)
  - `scr_kill_player` (`gml/scripts/scr_kill_player.gml`)
  - `scr_collisions_step` (`gml/scripts/scr_collisions_step.gml`)
  - `scr_player_step` (`gml/scripts/scr_player_step.gml`)
  - `scr_fx_step` (`gml/scripts/scr_fx_step.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 5. Update 2 Events on `obj_player` (`Objects`)

- `obj_player` → **Create** ← `gml/objects/obj_player/Create.gml`
- `obj_player` → **Draw** ← `gml/objects/obj_player/Draw.gml`

*(Also note: this update fixes a subtle ROM detail — each Option now uses its own independent 8-frame pulse counter (`PRG $A0C8–$A0DE`), so Options bought at different times pulse out of phase just like on NES.)*

### Step 7 Test Checklist (press **F5**)

Temporary Step 7 top-row test keys *(replace Step 6's `6`/`7`/`8`; removed in Step 8 once enemies drop capsules)*:
- **`6`** — spawn a capsule ahead of Vic Viper (`scr_spawn_capsule`: red for 1–15, **every 16th is blue**). Capsules spin at 6f/frame, drift left with the terrain (`0.5 px/f`, frozen when scroll stops), render in front of green trees, and despawn at `x < 8`.
- **`7`** — force-spawn a **blue** capsule ahead of Vic Viper *(plays `snd_sfx_capsule_blue`; enemy screen-clear arrives in Step 8)*.
- **`8`** — simulate a non-terrain hit (`scr_kill_player(false)`).

Things to verify:
- **Red capsules & gauge (`X` or `K` = NES B):**
  - Picking up a red capsule adds **`+500`** pts, plays `snd_sfx_capsule_red`, and shifts the orange highlight `1 → 2 → 3 → 4 → 5 → 6` (`SPEED UP`, `MISSILE`, `DOUBLE`, `LASER`, `OPTION`, `?`).
  - Pressing or holding **`X` / `K`** activates the highlighted slot, resets cursor to `0`, plays `snd_sfx_powerup`, and blanks out already-owned/maxed slots (`MISSILE`, active `DOUBLE`/`LASER`, `OPTION` at `2`, `?` while active).
  - Buy **`SPEED UP`** repeatedly (`SPEED UP` never blanks out; speeds rise `1.0 → 1.5 → 2.0 → 2.5 → 3.0 … 8.0 px/f`) and buy 2 **`OPTION`**s (note the spacing widens directly with `SPEED UP` — `33 px` at 4 Speed Ups — and Options bought a moment apart pulse out of phase!).
- **Secret wrap bonus (`7 → 1`):**
  - Wrap from `?` back to `SPEED UP` when the score's thousands digit is **`5`** (e.g., from `0000000`: collect **4** red capsules → `0002000`, spend on `LASER`, collect **6** → `0005000` with `?` lit, collect **1** more → jumps to **`0015500`**!).
  - Wrap when the thousands digit is **`0`** (e.g., keep wrapping to `0010xxx` / `0020xxx` / `0030xxx`) → unlocks **4-frame rapid autofire** while holding **Z / J / Space** (resets back to 20f on death).
- **Shield (`?`):**
  - Activate slot 6 (`?`): twin cyan orbs spin in front of Vic Viper (`HP = 5`, behind green foreground trees).
  - Tap **`8`** four times → drops `5 → 4 → 3 → 2 → 1` and turns **red** at `HP = 1`. Tap **`8`** a 5th time → Shield vanishes (`?` reappears in HUD). Tap **`8`** a 6th time → Vic Viper explodes.
  - Activate Shield again and fly straight into **rock** → dies immediately (terrain bypasses Shield).
- **Konami code (while paused):**
  - Press **Enter** to pause, then tap **`↑ ↑ ↓ ↓ ← → ← → B A`** (Arrows or WASD, `X`/`K`, `Z`/`J`/`Space`). Just like the original NES ROM, it triggers **silently** while paused — `MISSILE`, `OPTION`, and `?` blank out and the blue Shield appears immediately (grants `Shield 5`, `Missile`, `Speed 1`, `2 Options`). Press **Enter** to resume.
  - Pause and enter it a **second** time → ignored (1 use per game, plus `+1` per defeated boss in Step 11; press **`R`** to start a fresh game and use it again).

---

## Step 8 — Basic Air Enemies, Spawner, Explosions & Bonus Popups

*(Step 7 is confirmed working. Keep its imports. Add the following resources; do not import later ground-enemy or boss assets yet. `gml/` now contains 43 runnable files.)*

### 1. Import 12 Sprites (`Sprites`)

All are RGBA PNGs; leave **Remove Background** unchecked and load each `_stripN` as an automatically split strip.

| GMS Name | File | Frames / frame size | Origin `(X,Y)` |
| --- | --- | --- | --- |
| `spr_fan_blue` | `assets/sprites/enemies/spr_fan_blue_strip4.png` | 4 × `14×14` | `(-1,-1)` |
| `spr_fan_red` | `assets/sprites/enemies/spr_fan_red_strip4.png` | 4 × `14×14` | `(-1,-1)` |
| `spr_garun_blue` | `assets/sprites/enemies/spr_garun_blue_strip4.png` | 4 × `16×16` | `(0,0)` |
| `spr_garun_red` | `assets/sprites/enemies/spr_garun_red_strip4.png` | 4 × `16×16` | `(0,0)` |
| `spr_jumper_blue` | `assets/sprites/enemies/spr_jumper_blue_strip4.png` | 4 × `16×16` | `(0,0)` |
| `spr_jumper_red` | `assets/sprites/enemies/spr_jumper_red_strip4.png` | 4 × `16×16` | `(0,0)` |
| `spr_rugal_blue` | `assets/sprites/enemies/spr_rugal_blue_strip3.png` | 3 × `14×16` | `(0,0)` |
| `spr_rugal_red` | `assets/sprites/enemies/spr_rugal_red_strip3.png` | 3 × `14×16` | `(0,0)` |
| `spr_exp_fan` | `assets/sprites/fx/spr_exp_fan_strip3.png` | 3 × `15×16` | `(0,0)` |
| `spr_exp_enemy` | `assets/sprites/fx/spr_exp_enemy_strip4.png` | 4 × `15×16` | `(0,0)` |
| `spr_popup_5000` | `assets/sprites/pickups/spr_popup_5000.png` | 1 × `15×6` | `(-1,-5)` |
| `spr_popup_1up` | `assets/sprites/pickups/spr_popup_1up.png` | 1 × `14×6` | `(-1,-1)` |

`obj_game` calls `scr_apply_sprite_offsets()` to set the 24 exact player/capsule/enemy/FX origins. You may leave origins at `(0,0)` in the IDE.

### 2. Import 1 Sound (`Sounds`)

- `snd_sfx_enemy_explode` ← `assets/audio/sfx_enemy_explode.wav` (`rom_id $06`; one-shot, **Uncompressed - Not Streamed**, Mono, 44100 Hz, 16 Bit).

### 3. Add 3 Objects (`Objects`)

Do not place any of these in `rm_stage1`; code creates them dynamically.

- **`obj_enemy`** (`Visible = true`, `Solid = false`):
  - Create ← `gml/objects/obj_enemy/Create.gml`
  - Draw ← `gml/objects/obj_enemy/Draw.gml`
- **`obj_explosion`** (`Visible = true`, `Solid = false`):
  - Create ← `gml/objects/obj_explosion/Create.gml`
  - Draw ← `gml/objects/obj_explosion/Draw.gml`
- **`obj_popup`** (`Visible = true`, `Solid = false`):
  - Create ← `gml/objects/obj_popup/Create.gml`
  - Draw ← `gml/objects/obj_popup/Draw.gml`

### 4. Add 5 New Scripts & Replace 7 (`Scripts`)

**New:** `scr_spawn_enemy`, `scr_kill_enemy`, `scr_spawn_explosion`, `scr_enemies_step`, `scr_spawner_step` (each source is under `gml/scripts/` with the matching filename).

**Replace contents:** `scr_constants`, `scr_init_game`, `scr_init_checkpoint`, `scr_collisions_step`, `scr_fx_step`, `scr_game_step`, `scr_apply_sprite_offsets`.

`obj_game` events stay the same. Temporary Step 7 keys `6`, `7`, and `8` are removed; enemies now spawn from Stage 1 progress, and red enemies drop capsules when destroyed.

### Step 8 Test Checklist (press **F5**)

- Let the opening section scroll: blue Fan formations enter at ROM world positions `32, 96, 160, 224, 288`; Garun and further Fan waves follow. Garun arcs, Fan turns into its loop at `x < 96`, Jumper hops behind the green trees, and Rugal tracks Vic Viper vertically.
- Shoot enemies with **Z / J / Space**. Verify score increases, explosion animations advance every 6 frames and expire at their final frame, and the enemy explosion sound plays. A red enemy drops a red power-up capsule; collecting a red capsule advances the existing gauge and adds 500 points.
- Collect the blue capsule (every 16th spawned) to clear all visible normal enemies; cleared enemies do not recursively drop more capsules.
- At scroll `1520`, touch the invisible `5000` bonus trigger for `+5000` and its popup. At scroll `2664`, touch the invisible `1UP` trigger; it awards a life and popup only when the score's thousands digit is even.
- Confirm enemies/effects are cleared on death/respawn and pause freezes the game simulation.

*(The import guide reflects the Step 8 resource set; later ground units, bullets, and boss resources remain deferred to Steps 9–11.)*
