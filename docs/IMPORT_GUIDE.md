# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [x] **Step 1:** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [x] **Step 2:** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
- [x] **Step 3:** Audio & verified seamless looping (4 looping tracks, ROM fade-outs, pause chime, Stage 1 music transitions)
- [x] **Step 4:** Vic Viper player ship movement, banking, and thruster
- [ ] **Step 5 (current):** Terrain collision, death/respawn, checkpoints, and Game Over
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
- **Step 4:** `spr_vic_viper` (`assets/sprites/player/spr_vic_viper_strip3.png`, 3× `26×13`, origin `(10, 0)`), `obj_player` (`Create`, `Draw`, not placed in `rm_stage1`), `scr_apply_sprite_offsets`, `scr_player_step`.

---

## Step 5 — Terrain Collision, Death/Respawn, Checkpoints & Game Over

*(Only add/update the items below — leave all Step 1–4 backgrounds, sprites, sounds, `scr_draw_hud`, `scr_play_bgm`, `scr_fx_step`, `obj_fg_trees`, and `obj_game`'s `Step`/`Draw`/`Draw GUI`/`Game End` untouched.)*

### 1. Import 1 Sprite (`Sprites`)

Import this RGBA PNG strip from `assets/sprites/player/` (**exact case-sensitive name**, **Remove Background** unchecked):
- In GMS 1.4, **Load Sprite** auto-splits `_strip4.png` into 4 subimages (or use **Edit Sprite → File → Create from Strip**: `Number of images = 4`, `Images per row = 4`, `Image width = 28`, `Image height = 15`).
- Set Origin `X = 6, Y = 0` (also enforced automatically at startup by `scr_apply_sprite_offsets()`).

| GMS Name | File | Frames | Frame Size | Origin `(X, Y)` |
| --- | --- | ---: | :---: | :---: |
| `spr_player_death` | `assets/sprites/player/spr_player_death_strip4.png` | 4 | `28×15` | `(6, 0)` |

### 2. Import 2 Sounds (`Sounds`)

Import these 2 one-shot WAVs from `assets/audio/` (**exact case-sensitive names**, **Uncompressed - Not Streamed**, **Mono**, **44100 Hz**, **16 Bit**):

| GMS Name | File | Duration | Loops |
| --- | --- | ---: | :---: |
| `snd_sfx_player_death` | `assets/audio/sfx_player_death.wav` | 2.093 s | No |
| `snd_bgm_game_over` | `assets/audio/bgm_game_over.wav` | 4.735 s | No |

*(13 one-shot WAVs remain in `assets/audio/` for Steps 6–11.)*

### 3. Add 5 New Scripts & Replace 5 Scripts (`Scripts`)

- **New:**
  - `scr_stage1_collision_data` (`gml/scripts/scr_stage1_collision_data.gml`) — 480×8-byte ROM collision bitmap (`$0500–$06FF`)
  - `scr_tile_solid` (`gml/scripts/scr_tile_solid.gml`)
  - `scr_kill_player` (`gml/scripts/scr_kill_player.gml`)
  - `scr_collisions_step` (`gml/scripts/scr_collisions_step.gml`)
  - `scr_init_checkpoint` (`gml/scripts/scr_init_checkpoint.gml`)
- **Replace contents:**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_apply_sprite_offsets` (`gml/scripts/scr_apply_sprite_offsets.gml`)
  - `scr_init_game` (`gml/scripts/scr_init_game.gml`)
  - `scr_player_step` (`gml/scripts/scr_player_step.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 4. Update 3 Object Events (`Objects`)

- `obj_game` → **Create** ← `gml/objects/obj_game/Create.gml` *(adds `scr_stage1_collision_data();`)*
- `obj_player` → **Create** ← `gml/objects/obj_player/Create.gml`
- `obj_player` → **Draw** ← `gml/objects/obj_player/Draw.gml`

### Step 5 Test Checklist (press **F5**)

- Hold **Tab** until terrain enters (`scroll_x >= 1024`), then fly into a rock ceiling, mountain, or floor:
  - Scrolling freezes immediately, BGM stops, `snd_sfx_player_death` plays, and the 4-frame explosion plays in front of foreground trees (frames `0, 1, 2, 3, 3` at 10 frames/step, hidden after `50` frames).
  - **Enter** cannot pause during the 2-second (`120`-frame) death sequence.
  - Note: in NES *Gradius*, player-vs-terrain uses a single point probe at `(x, y)` (`PRG $C3A3`), so thin wingtips can graze slightly closer than a full bounding box — and the green foreground trees at the floor are passable (only solid rock kills you).
- **Checkpoints & respawn:**
  - After `120` frames, lives drop `3 → 2 → 1 → 0` and Vic Viper respawns at `(80, 96)` at the highest passed even screen: `0` (starfield), `512` (starfield, shortly before terrain enters), `1024`, `1536`, or `2048` (max checkpoint, so dying past `2048` — including the volcanoes or boss arena — respawns at `2048`).
  - Respawning at `0` or `512` starts *Beginning of the History* (`snd_bgm_stage_intro`); respawning at `1024`, `1536`, or `2048` starts *Challenger 1985* (`snd_bgm_stage1`).
- **Temporary `5` key** *(replaces Step 4's `4` key; removed in Step 6)*: tap top-row **`5`** during play to trigger a test death anywhere (handy for testing starfield checkpoints `0` / `512` or cycling straight to Game Over).
- **Game Over:**
  - Dying when lives show `0` hides the ship, shows **`1P  GAME OVER`** in the HUD bar, and plays `snd_bgm_game_over` once.
  - Press **Enter** or **R** to start a fresh game (`scroll_x = 0`, lives back to `3`, intro BGM).
