# GameMaker Studio 1.4.1760 Import Guide (Core + Stage 1)

This guide walks you through importing the extracted assets and GML code into a brand-new **GMS 1.4.1760** project. No `.project.gmx` or `.gmx` files are included — you create the project yourself and drop in each resource below.

> **Important naming rule:** Resource names must match the exact `spr_*`, `bg_*`, `snd_*`, `scr_*`, and `obj_*` names listed below (GMS 1.4 is case-sensitive).

---

## Step 1 — Create the Project & Global Settings

1. In GMS 1.4.1760, choose **New → GameMaker Language Project** and save it wherever you like.
2. Open **Global Game Settings → Windows → Graphics** (or your target platform):
   - Uncheck **Interpolate colors between pixels** (keeps crisp nearest-neighbor NES pixels; `obj_game` also sets `texture_set_interpolation(false)` at runtime).
   - Confirm **Texture Page Size** is at least **2048 × 2048** (default in GMS 1.4). All background chunks are `≤ 2048 px` wide so they fit cleanly without downscaling.
   - Check **Allow the player to resize the game window** if desired (keep aspect ratio enabled).

---

## Step 2 — Import the 4 Background Chunks (`Backgrounds`)

Import from `assets/maps/stage1_playfield_chunks/` (leave **Tile Set** unchecked and **Transparent** unchecked — the PNGs already carry alpha where needed):

| GMS Name | File | Dimensions |
| --- | --- | --- |
| `bg_stage1_part0` | `assets/maps/stage1_playfield_chunks/bg_stage1_part0.png` | `2048 × 209` |
| `bg_stage1_part1` | `assets/maps/stage1_playfield_chunks/bg_stage1_part1.png` | `1792 × 209` |
| `bg_stage1_trees_part0` | `assets/maps/stage1_playfield_chunks/bg_stage1_trees_part0.png` | `2048 × 209` |
| `bg_stage1_trees_part1` | `assets/maps/stage1_playfield_chunks/bg_stage1_trees_part1.png` | `1792 × 209` |

*(Optional reference files: `stage1_playfield.png`, `stage1_trees_overlay.png`, `stage1_collision_overlay.png`, and `assets/tilesets/*.png` do not need to be imported to play Stage 1.)*

---

## Step 3 — Import the 52 Sprite Strips (`Sprites`)

All 52 PNGs live under `assets/sprites/` with clean RGBA transparency (multi-frame strips end in `_stripN.png`; single-frame sprites end in `.png`).

- **Tip (fast strip import):** In GMS 1.4, drag-and-drop each `*_stripN.png` onto the **Sprites** folder (or open **Edit Sprite → File → Create from Strip** using `Number of images = N`, `Images per row = N`, `Image width = W`, `Image height = H`, offsets `0`).
- **Do NOT use "Remove Background"** — alpha is already baked in (black pixels inside sprites are intentionally opaque where needed).
- **Collision masks:** Leave default — all collision is computed in GML using exact NES ROM formulas.
- **Origins:** `scr_apply_sprite_offsets()` automatically calls `sprite_set_offset()` for all 52 sprites at startup, so you can leave origins at `(0, 0)` (or enter the `Origin` column below if you want accurate preview in the sprite editor).
- **Subfolders:** `player/`, `pickups/`, `enemies/`, `boss/`, `fx/`, `hud/`.

| GMS Name | File (under `assets/sprites/`) | Frames | Frame Size | Origin `(x, y)` |
| --- | --- | ---: | --- | --- |
| `spr_vic_viper` | `player/spr_vic_viper_strip3.png` | 3 | `26 × 13` | `(10, 0)` |
| `spr_option` | `player/spr_option_strip2.png` | 2 | `16 × 10` | `(8, -3)` |
| `spr_shield_blue` | `player/spr_shield_blue_strip4.png` | 4 | `8 × 16` | `(-15, 1)` |
| `spr_shield_red` | `player/spr_shield_red_strip4.png` | 4 | `8 × 16` | `(-15, 1)` |
| `spr_player_death` | `player/spr_player_death_strip4.png` | 4 | `28 × 15` | `(6, 0)` |
| `spr_shot` | `player/spr_shot.png` | 1 | `8 × 3` | `(0, -7)` |
| `spr_double` | `player/spr_double.png` | 1 | `7 × 7` | `(-9, 0)` |
| `spr_laser` | `player/spr_laser.png` | 1 | `16 × 2` | `(0, -7)` |
| `spr_missile_fall` | `player/spr_missile_fall.png` | 1 | `7 × 8` | `(-1, 0)` |
| `spr_missile_ground` | `player/spr_missile_ground.png` | 1 | `8 × 4` | `(0, -8)` |
| `spr_capsule_red` | `pickups/spr_capsule_red_strip3.png` | 3 | `16 × 14` | `(0, -1)` |
| `spr_capsule_blue` | `pickups/spr_capsule_blue_strip3.png` | 3 | `16 × 14` | `(0, -1)` |
| `spr_popup_5000` | `pickups/spr_popup_5000.png` | 1 | `15 × 6` | `(-1, -5)` |
| `spr_popup_1up` | `pickups/spr_popup_1up.png` | 1 | `14 × 6` | `(-1, -1)` |
| `spr_fan_blue` | `enemies/spr_fan_blue_strip4.png` | 4 | `14 × 14` | `(-1, -1)` |
| `spr_fan_red` | `enemies/spr_fan_red_strip4.png` | 4 | `14 × 14` | `(-1, -1)` |
| `spr_rugal_blue` | `enemies/spr_rugal_blue_strip3.png` | 3 | `14 × 16` | `(0, 0)` |
| `spr_rugal_red` | `enemies/spr_rugal_red_strip3.png` | 3 | `14 × 16` | `(0, 0)` |
| `spr_garun_blue` | `enemies/spr_garun_blue_strip4.png` | 4 | `16 × 16` | `(0, 0)` |
| `spr_garun_red` | `enemies/spr_garun_red_strip4.png` | 4 | `16 × 16` | `(0, 0)` |
| `spr_jumper_blue` | `enemies/spr_jumper_blue_strip4.png` | 4 | `16 × 16` | `(0, 0)` |
| `spr_jumper_red` | `enemies/spr_jumper_red_strip4.png` | 4 | `16 × 16` | `(0, 0)` |
| `spr_ducker_floor_blue` | `enemies/spr_ducker_floor_blue_strip6.png` | 6 | `16 × 16` | `(0, 0)` |
| `spr_ducker_floor_red` | `enemies/spr_ducker_floor_red_strip6.png` | 6 | `16 × 16` | `(0, 0)` |
| `spr_ducker_ceil_blue` | `enemies/spr_ducker_ceil_blue_strip6.png` | 6 | `16 × 16` | `(0, 0)` |
| `spr_ducker_ceil_red` | `enemies/spr_ducker_ceil_red_strip6.png` | 6 | `16 × 16` | `(0, 0)` |
| `spr_turret_floor_blue` | `enemies/spr_turret_floor_blue_strip6.png` | 6 | `14 × 15` | `(-1, -1)` |
| `spr_turret_floor_red` | `enemies/spr_turret_floor_red_strip6.png` | 6 | `14 × 15` | `(-1, -1)` |
| `spr_turret_ceil_blue` | `enemies/spr_turret_ceil_blue_strip6.png` | 6 | `14 × 15` | `(-1, 0)` |
| `spr_turret_ceil_red` | `enemies/spr_turret_ceil_red_strip6.png` | 6 | `14 × 15` | `(-1, 0)` |
| `spr_hatch_floor_blue` | `enemies/spr_hatch_floor_blue.png` | 1 | `32 × 27` | `(0, -5)` |
| `spr_hatch_floor_red` | `enemies/spr_hatch_floor_red.png` | 1 | `32 × 27` | `(0, -5)` |
| `spr_hatch_ceil_blue` | `enemies/spr_hatch_ceil_blue.png` | 1 | `32 × 27` | `(0, 0)` |
| `spr_hatch_ceil_red` | `enemies/spr_hatch_ceil_red.png` | 1 | `32 × 27` | `(0, 0)` |
| `spr_rush` | `enemies/spr_rush_strip8.png` | 8 | `16 × 16` | `(0, 0)` |
| `spr_volcano_rock` | `enemies/spr_volcano_rock.png` | 1 | `11 × 10` | `(-3, -4)` |
| `spr_enemy_bullet` | `enemies/spr_enemy_bullet.png` | 1 | `6 × 6` | `(-9, -8)` |
| `spr_big_core_hull` | `boss/spr_big_core_hull.png` | 1 | `32 × 48` | `(-8, 2)` |
| `spr_big_core_core` | `boss/spr_big_core_core_strip2.png` | 2 | `16 × 16` | `(-16, 6)` |
| `spr_big_core_barriers` | `boss/spr_big_core_barriers_strip6.png` | 6 | `24 × 32` | `(8, 14)` |
| `spr_big_core_laser` | `boss/spr_big_core_laser.png` | 1 | `16 × 4` | `(0, -1)` |
| `spr_exp_fan` | `fx/spr_exp_fan_strip3.png` | 3 | `15 × 16` | `(0, 0)` |
| `spr_exp_enemy` | `fx/spr_exp_enemy_strip4.png` | 4 | `15 × 16` | `(0, 0)` |
| `spr_exp_large` | `fx/spr_exp_large_strip5.png` | 5 | `32 × 32` | `(0, 0)` |
| `spr_exp_boss` | `fx/spr_exp_boss_strip6.png` | 6 | `48 × 48` | `(8, 8)` |
| `spr_hud_gauge_blue` | `hud/spr_hud_gauge_blue_strip7.png` | 7 | `32 × 8` | `(0, 0)` |
| `spr_hud_gauge_orange` | `hud/spr_hud_gauge_orange_strip7.png` | 7 | `32 × 8` | `(0, 0)` |
| `spr_hud_life_icon` | `hud/spr_hud_life_icon.png` | 1 | `8 × 8` | `(0, 0)` |
| `spr_hud_digits` | `hud/spr_hud_digits_strip10.png` | 10 | `8 × 8` | `(0, 0)` |
| `spr_hud_1p` | `hud/spr_hud_1p.png` | 1 | `16 × 8` | `(0, 0)` |
| `spr_hud_hi` | `hud/spr_hud_hi.png` | 1 | `16 × 8` | `(0, 0)` |
| `spr_hud_gameover` | `hud/spr_hud_gameover.png` | 1 | `104 × 8` | `(0, 0)` |

*(Exact paths and notes are also in `assets/sprites/sprites_manifest.json`.)*

---

## Step 4 — Import the 20 Sounds (`Sounds`)

All files are 44.1 kHz, 16-bit mono PCM WAVs under `assets/audio/`.

- For **looping BGM & rumble**, set **Attributes → Uncompressed - Not Streamed** (or **Uncompressed**) so `audio_sound_set_track_position()` seeks with sample accuracy in GMS 1.4.1760 (streaming/OGG can introduce a small seek delay on loop points).
- For **one-shot SFX**, leave **Uncompressed - Not Streamed**, **Mono**, **44100 Hz**, **16 Bit**.
- `snd_bgm_game_start` is included for the upcoming title/start-screen milestone (optional to import now, recommended so all 20 are ready).

| GMS Name | File | Duration | Loops | Loop Start (s) | Loop End (s) |
| --- | --- | ---: | --- | ---: | ---: |
| `snd_bgm_game_start` | `assets/audio/bgm_game_start.wav` | 1.035 s | No | — | — |
| `snd_bgm_stage_intro` | `assets/audio/bgm_stage_intro.wav` | 29.834 s | Yes | `12.795601` | `29.834195` |
| `snd_bgm_stage1` | `assets/audio/bgm_stage1.wav` | 27.971 s | Yes | `7.204807` | `27.970612` |
| `snd_bgm_boss` | `assets/audio/bgm_boss.wav` | 7.704 s | Yes | `1.314512` | `7.703605` |
| `snd_bgm_game_over` | `assets/audio/bgm_game_over.wav` | 4.735 s | No | — | — |
| `snd_sfx_shot` | `assets/audio/sfx_shot.wav` | 0.377 s | No | — | — |
| `snd_sfx_laser` | `assets/audio/sfx_laser.wav` | 0.512 s | No | — | — |
| `snd_sfx_metal_hit` | `assets/audio/sfx_metal_hit.wav` | 0.283 s | No | — | — |
| `snd_sfx_enemy_explode` | `assets/audio/sfx_enemy_explode.wav` | 0.458 s | No | — | — |
| `snd_sfx_ducker_explode` | `assets/audio/sfx_ducker_explode.wav` | 0.459 s | No | — | — |
| `snd_sfx_rock_explode` | `assets/audio/sfx_rock_explode.wav` | 0.418 s | No | — | — |
| `snd_sfx_hatch_explode` | `assets/audio/sfx_hatch_explode.wav` | 0.382 s | No | — | — |
| `snd_sfx_capsule_blue` | `assets/audio/sfx_capsule_blue.wav` | 1.031 s | No | — | — |
| `snd_sfx_capsule_red` | `assets/audio/sfx_capsule_red.wav` | 0.706 s | No | — | — |
| `snd_sfx_powerup` | `assets/audio/sfx_powerup.wav` | 0.802 s | No | — | — |
| `snd_sfx_volcano_rumble` | `assets/audio/sfx_volcano_rumble.wav` | 2.513 s | Yes | `0.016644` | `2.512540` |
| `snd_sfx_bonus_1up` | `assets/audio/sfx_bonus_1up.wav` | 1.328 s | No | — | — |
| `snd_sfx_pause` | `assets/audio/sfx_pause.wav` | 0.683 s | No | — | — |
| `snd_sfx_boss_explode` | `assets/audio/sfx_boss_explode.wav` | 1.223 s | No | — | — |
| `snd_sfx_player_death` | `assets/audio/sfx_player_death.wav` | 2.093 s | No | — | — |

---

## Step 5 — Import the 28 Scripts (`Scripts`)

Create one script per file in `gml/scripts/` (or right-click **Scripts → Add Existing** / copy-paste the contents). Keep the filename without `.gml` as the script name:

- `scr_constants`
- `scr_stage1_collision_data` *(auto-generated 480×8 collision bitmap)*
- `scr_stage1_spawns` *(auto-generated 92 spawns + volcano tables)*
- `scr_apply_sprite_offsets`
- `scr_init_game`
- `scr_init_checkpoint`
- `scr_game_step`
- `scr_tile_solid`
- `scr_add_score`
- `scr_update_rank`
- `scr_play_bgm`
- `scr_powerup_advance`
- `scr_powerup_activate`
- `scr_spawn_explosion`
- `scr_spawn_capsule`
- `scr_spawn_enemy`
- `scr_spawner_step`
- `scr_fire_enemy_bullet`
- `scr_fire_player_weapon`
- `scr_player_step`
- `scr_enemies_step`
- `scr_big_core_step`
- `scr_enemy_bullets_step`
- `scr_kill_enemy`
- `scr_kill_player`
- `scr_collisions_step`
- `scr_fx_step`
- `scr_draw_hud`

---

## Step 6 — Create the 10 Objects (`Objects`)

Create each object with **Sprite = `<no sprite>`**, **Visible = checked**, **Solid = unchecked**, **Persistent = unchecked**, add the listed events with an **Execute a piece of code** action, and paste the matching `.gml` file from `gml/objects/<object>/`.

*(Depths are also set in each object's `Create` event, so IDE depth values are optional.)*

| Object | Depth | Events to Add (file under `gml/objects/<object>/`) |
| --- | ---: | --- |
| `obj_game` | `100` | `Create` (`Create.gml`), `Step → Step` (`Step.gml`), `Draw → Draw` (`Draw.gml`), `Draw → Draw GUI` (`Draw_GUI.gml`), `Other → Game End` (`Game_End.gml`) |
| `obj_fg_trees` | `-8` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_player` | `0` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_player_shot` | `-2` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_enemy` | `-12` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_enemy_bullet` | `-16` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_capsule` | `-14` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_explosion` | `-20` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_popup` | `-25` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |
| `obj_big_core` | `0` | `Create` (`Create.gml`), `Draw → Draw` (`Draw.gml`) |

---

## Step 7 — Create the Room (`Rooms`) & Run

1. Create **one** room named `rm_stage1`:
   - **Settings:** Width `256`, Height `240`, Speed `60`.
   - **Backgrounds:** Background color = Black (`#000000`), check **Draw background color**.
   - **Views:** Check **Enable the use of Views**, check **Visible when room starts** for **View 0**, set View in room `W = 256, H = 240`, Port on screen `W = 768, H = 720`.
   - **Objects:** Place **one** instance of `obj_game` at `(0, 0)`. (All other instances are spawned automatically by code.)
2. Press **F5** (Run)!

---

## Controls

| Action | Keys |
| --- | --- |
| Move (D-pad) | **Arrow keys** or **WASD** |
| Fire (NES **A**) | **Z**, **J**, or **Space** (tap for rapid shot, hold for autofire) |
| Power-Up (NES **B**) | **X** or **K** |
| Pause / Start | **Enter** (also restarts after Game Over or Stage 1 Clear) |
| Konami Code (while paused) | **U U D D L R L R B A** (using the keys above) |
| Restart (on Game Over / Clear) | **R** or **Enter** |
| Cycle window scale (1×–4×) | **F1** |
