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
- [ ] **Step 6 (current):** Player shooting, weapons (Normal / Double / Laser / Missile), and Options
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
- **Step 4:** `spr_vic_viper` (`assets/sprites/player/spr_vic_viper_strip3.png`, 3× `26×13`, origin `(10, 0)`), `obj_player` (`Create`, `Draw`, not placed in `rm_stage1`), `scr_apply_sprite_offsets`, `scr_player_step`.
- **Step 5:** `spr_player_death` (`assets/sprites/player/spr_player_death_strip4.png`, 4× `28×15`, origin `(6, 0)`), 2 one-shot sounds (`snd_sfx_player_death`, `snd_bgm_game_over`), `scr_stage1_collision_data`, `scr_tile_solid`, `scr_kill_player`, `scr_collisions_step`, `scr_init_checkpoint`.

---

## Step 6 — Player Shooting, Weapons & Options

*(Only add/update the items below — leave all Step 1–5 backgrounds, sprites, sounds, `scr_draw_hud`, `scr_play_bgm`, `scr_fx_step`, `scr_stage1_collision_data`, `scr_tile_solid`, `scr_kill_player`, `scr_collisions_step`, `scr_init_game`, `obj_game`, and `obj_fg_trees` untouched.)*

### 1. Import 6 Sprites (`Sprites`)

Import these 6 RGBA PNGs from `assets/sprites/player/` (**exact case-sensitive names**, **Remove Background** unchecked):
- `spr_option_strip2.png` auto-splits into 2 frames on **Load Sprite** (or **Create from Strip**: `2` images, `2` per row, `16×10`). The other 5 are single-frame PNGs (no `_strip1` suffix).
- **You do NOT need to type the negative origins manually** — `scr_apply_sprite_offsets()` applies all 6 exact ROM origins automatically at startup (they are listed below for reference only).

| GMS Name | File | Frames | Frame Size | Origin `(X, Y)` |
| --- | --- | ---: | :---: | :---: |
| `spr_option` | `assets/sprites/player/spr_option_strip2.png` | 2 | `16×10` | `(8, -3)` |
| `spr_shot` | `assets/sprites/player/spr_shot.png` | 1 | `8×3` | `(0, -7)` |
| `spr_double` | `assets/sprites/player/spr_double.png` | 1 | `7×7` | `(-9, 0)` |
| `spr_laser` | `assets/sprites/player/spr_laser.png` | 1 | `16×2` | `(0, -7)` |
| `spr_missile_fall` | `assets/sprites/player/spr_missile_fall.png` | 1 | `7×8` | `(-1, 0)` |
| `spr_missile_ground` | `assets/sprites/player/spr_missile_ground.png` | 1 | `8×4` | `(0, -8)` |

### 2. Import 2 Sounds (`Sounds`)

Import these 2 one-shot WAVs from `assets/audio/` (**exact case-sensitive names**, **Uncompressed - Not Streamed**, **Mono**, **44100 Hz**, **16 Bit**):

| GMS Name | File | Duration | Loops |
| --- | --- | ---: | :---: |
| `snd_sfx_shot` | `assets/audio/sfx_shot.wav` | 0.377 s | No |
| `snd_sfx_laser` | `assets/audio/sfx_laser.wav` | 0.512 s | No |

*(Missiles share no separate firing SFX in NES Gradius. 11 one-shot WAVs remain in `assets/audio/` for Steps 7–11.)*

### 3. Add 1 New Object (`Objects`)

- Create **`obj_player_shot`** (`Depth = -2`, `Visible = true`, `Solid = false`, `Persistent = false`; no sprite needed — `Draw` selects the sprite from `s_type`).
- **Do NOT place `obj_player_shot` in `rm_stage1`** — spawned automatically when firing.
- Add **2 events** (each using **Execute a piece of code**):
  - **Create** ← `gml/objects/obj_player_shot/Create.gml`
  - **Draw** ← `gml/objects/obj_player_shot/Draw.gml`

### 4. Add 1 New Script & Replace 5 Scripts (`Scripts`)

- **New:**
  - `scr_fire_player_weapon` (`gml/scripts/scr_fire_player_weapon.gml`)
- **Replace contents:**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_apply_sprite_offsets` (`gml/scripts/scr_apply_sprite_offsets.gml`)
  - `scr_init_checkpoint` (`gml/scripts/scr_init_checkpoint.gml`)
  - `scr_player_step` (`gml/scripts/scr_player_step.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 5. Update 2 Events on `obj_player` (`Objects`)

- `obj_player` → **Create** ← `gml/objects/obj_player/Create.gml`
- `obj_player` → **Draw** ← `gml/objects/obj_player/Draw.gml`

### Step 6 Test Checklist (press **F5**)

- Press or hold **Z**, **J**, or **Space** (NES **A** button) to fire:
  - **Tap** fires immediately; up to **2** shots on screen at once for Vic Viper.
  - **Hold** autofires every `20` frames (~3 shots/sec) with `snd_sfx_shot`.
- Use the **temporary Step 6 test keys** *(replace Step 5's `5` key; removed in Step 7)* and notice the bottom HUD gauge automatically blanks out already-owned slots:
  - Top-row **`6`** — cycle **Normal → Double → Laser**:
    - **Double:** fires 1 straight shot + 1 diagonal-up (`+4, -4`) shot simultaneously per emitter (`snd_sfx_shot`); diagonal-up culls at `y < 16` or on ceiling rock.
    - **Laser:** fast cyan beam (`+12 px/f`, up to 2 active per emitter, `snd_sfx_laser`), stops on solid terrain or `x >= 240`.
  - Top-row **`7`** — toggle **Missile**: drops at `(+0.5, +2)` (`spr_missile_fall`), switches to `spr_missile_ground` and crawls right along flat rock floors at `(+2, 0)`, and disappears against vertical walls or off-screen (`x >= 248` / `y >= 200`).
  - Top-row **`8`** — cycle **Options `0 → 1 → 2`**: glowing orbs pulse every `8` frames, follow Vic Viper's exact movement path (`11` and `22` movement frames behind), **stop moving** whenever Vic Viper stands still, and fire matching weapons/missiles (up to `9` projectiles total: `6` primary + `3` missiles).
- Fly into rock to die: shots already in flight finish/cull during the explosion, then all weapons, Options, and projectiles clear cleanly on checkpoint respawn (and on **R**).
