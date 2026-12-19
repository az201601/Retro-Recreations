# NES *Gradius* (USA) — Core Engine & Stage 1 Technical Specification

All numbers, tables, hitboxes, timings, palettes, and audio loop points below were extracted and verified directly from `Gradius (USA).nes` (65,552 bytes, iNES Mapper 3 CNROM, 32 KiB PRG-ROM `$8000–$FFFF`, 4 × 8 KiB CHR-ROM banks) using headless FCEUX 2.8.1 (`tools/emu/fceux`) and `tools/extract_assets.py`.

---

## 1. Working Defaults & Scope

- **Milestone:** Core Engine + Stage 1 (Volcano) through Big Core and Stage 1 completion (`scroll_x = $0E00 = 3584`). Title screen, continue screen, and Stages 2–7 follow in later milestones.
- **Target engine:** GameMaker Studio **1.4.1760** (strict GMS 1.4 GML: no `#macro`, `enum`, `function`, structs, array literals, `layer_*`, or `camera_*`). No `.project.gmx` or `.gmx` files are generated.
- **Color palette:** FCEUX 2.8.1 built-in default 64-color NES master palette (extracted from FCEUX PNG `PLTE[128..191]` into `assets/palette/fceux_default.pal`, 192 bytes).
- **Viewport:** Native **256 × 240** NTSC PPU resolution, vertical scroll `$13 = 12`, sprite-0 split at **`y = 209`**.
  - Playfield: `y = 0..208` (`256 × 209`)
    - `y = 0..6`: black border
    - `y = 7..19`: ceiling terrain band
    - `y = 20..195`: playable corridor (green foreground trees at `y ≈ 188..195` are passable and render **in front of** behind-BG OAM sprites)
    - `y = 196..208`: floor terrain band
  - HUD: `y = 209..239` (`256 × 31`)
- **Frame rate note:** NES NTSC runs at **60.0988 Hz**; GMS 1.4 uses `room_speed = 60` (~0.16% slower). Every timer and velocity in GML matches the ROM's **per-frame** integer/fixed-point values 1:1.

---

## 2. Hard Caps & Entity Pools

| Pool | NES RAM | Cap | Iteration / Notes |
| --- | --- | --- | --- |
| Active Options | `$45` | **2** | Follow 24-slot circular movement history at offsets `-11` and `-22` |
| Player Shots | `$0163,X` | **9** | Slots `0..2` primary A, `3..5` primary B / Double up, `6..8` Missile (`0/3/6` ship, `1/4/7` Opt 1, `2/5/8` Opt 2) |
| Enemies | `$030C,X` | **10** | Reverse order `9 → 0` (Big Core uses slot 9 core before slot 8 hull) |
| Enemy Bullets | — | **10** | Shared by aimed bullets and Big Core lasers |

---

## 3. Player (Vic Viper), Options & Weapons

- **Spawn position:** `(80, 96)` (`$50, $60`, PRG `$9BD4`).
- **Clamp bounds:** `x ∈ [16, 240]`, `y ∈ [16, 192]` (`$10..$F0`, `$10..$C0`).
- **Movement speed** (PRG `$A00B`): `min(speed_lvl + 2, 16) × 0.5` px/frame (`1.0` to `8.0` px/f). X and Y are applied **independently** (no diagonal normalization). `speed_lvl` (`$40`) itself is uncapped when activating `SPEED UP`.
- **Banking animation** (PRG `$A0BA`): 8-frame delay before tilting (`spr_vic_viper`: frame `0` neutral, `1` down, `2` up).
- **Option trail** (PRG `$A080`, `$A2AA`): 24-slot ring buffer advances **only** on frames when at least one D-pad direction is held. Option 1 reads `head - 11`, Option 2 reads `head - 22`. Orb sprite toggles every 8 frames.
- **Firing & autofire** (PRG `$9B5E`, `$A100`):
  - Tapping **A** fires immediately (subject to per-emitter slot availability).
  - Holding **A** repeats every **20** frames (`$14`), or **4** frames after triggering the red-capsule rapid-fire secret (PRG `$8958`).
- **Projectiles:**

| Type | ID (`$0163`) | Spawn Offset | Velocity (px/f) | Terrain Probe | Despawn | Special |
| --- | --- | --- | --- | --- | --- | --- |
| Normal Shot | `0` | `(+8, 0)` | `(+7, 0)` | `(x, y)` | `x ≥ 248` | Max 2 active per emitter |
| Laser | `1` | `(+8, 0)` | `(+12, 0)` | `(x + 11, y)` | `x ≥ 240` | Pierces 1-HP enemies; absorbed by multi-HP / Big Core |
| Double (up) | `2` | `(0, 0)` | `(+4, -4)` | `(x, y)` | `y < 16` or `x ≥ 248` | Paired with 1 Normal Shot in slot A |
| Missile | `3` | `(0, +6)` | Fall `(+0.5, +2)` / Crawl `(+2, 0)` | Ground `(x, y + 4)`; wall `(x + 8, y - 4)` | `y ≥ 200` or `x ≥ 248` | Deals **2 dmg** to multi-HP targets with `size_idx ≠ 0` |

- **Shield (`?`):** 5 HP (`$46`), no post-hit invulnerability frames. Sprite switches from `spr_shield_blue` (HP 2–5) to `spr_shield_red` (HP 1), 4 frames/subimage. **Terrain collisions bypass the shield.**
- **Death** (PRG `$C0FA`, `$C1E0`): 120-frame sequence, plays `snd_sfx_player_death` (`$F7`), frames `0, 1, 2, 3, 3` at 10 frames/step (hidden after frame 50).

---

## 4. Collision & Terrain Bitmap

- **Unsigned 8-bit ROM wrap:** Every AABB check evaluates `(ax - bx) & 255 < w` and `(ay - by - 1) & 255 < h` (the `-1` comes from the 6502 `SBC` borrow `C=0` after the failed `BCS` branch).
- **Player shot vs. enemy** (PRG `$BFCE–$C02B`):
  - Shot anchor offsets & hit widths:
    - Normal (`0`): `xoff = 8`, `xwid = 16`, `yoff = 8`
    - Laser (`1`): `xoff = 16`, `xwid = 48`, `yoff = 8` (16 px drawn sprite, 48 px ROM hitbox width)
    - Double (`2`): `xoff = 8`, `xwid = 16`, `yoff = 8`
    - Missile (`3`): `xoff = 8`, `xwid = 16`, `yoff = 0`
  - Enemy size table (`size_idx` `0..3`): `16×16`, `32×32`, `48×48`, `16×2` (Big Core core trench).
  - *Authentic NES quirk:* Player-shot X overlap compares against `xwid` (not `EN_SIZEX[sz]`), and Big Core's core (`slot 9`, `16×2`) is tested **before** its hull (`slot 8`, `48×48`).
- **Player vs. enemy** (PRG `$C105`): anchor `(px + 4, py + 8)` against `(EN_SIZEX[sz], EN_SIZEY[sz])`.
- **Player vs. enemy bullet** (PRG `$C202–$C245`):
  - Normal bullet (`bsize 0`): offset `(0, 0)`, box `16 × 8`.
  - Big Core laser (`bsize 2`): offset `(+6, +12)`, box `22 × 18`.
- **Terrain bitmap** (PRG `$C3D3–$C40E`): `480 × 8` bytes (`$0500–$06FF`), 2 bits per `8×8` tile (`0` = empty, `1`/`3` = solid, `2` = destructible — none in Stage 1).
  - Lookup: `col = (floor(scroll_x) + sx + 8) >> 3`, `row = (sy + 20) >> 3`, value `(s1_col[col * 8 + (row >> 2)] >> ((row & 3) * 2)) & 3`.
  - Stored in `gml/scripts/scr_stage1_collision_data.gml` and visualized in `assets/maps/stage1_collision_overlay.png`.
  - *Verified quirk:* The non-solid gap at `col = 223..226`, `row = 24` was confirmed directly in live NES RAM `$0500`.

---

## 5. Power-Ups, Scoring, Rank & Flow

- **Gauge order** (indices `1..6`): `SPEED UP`, `MISSILE`, `DOUBLE`, `LASER`, `OPTION`, `?` (Shield).
  - Already-owned / maxed slots draw the blank box (subimage `6`), including `MISSILE` when owned, active primary (`DOUBLE` or `LASER`), `OPTION` when `≥ 2`, and `?` when `shield_hp > 0`.
- **Red capsule:** `+500` pts, advances cursor `1..6`. Wrapping `7 → 1` checks `td = floor(score / 1000) mod 10` (low nibble of `$07E5`):
  - `td == 0`: sets autofire delay to **4 frames**.
  - `td == 5`: awards **+10,000** pts.
- **Blue capsule:** Every **16th** spawned capsule (`capsule_counter` wraps `15 → 0`). Destroys all normal on-screen enemies (no capsule drops from the cleared enemies).
- **Scoring:** 7 digits (trailing zero), max `9,999,990`, default HI `0050000` (PRG `$8052`), 1UP every `100,000` pts (PRG `$84D3`).
- **Lives & checkpoints:** Starts at `3` (`$82FA`, displays `3, 2, 1, 0`; Game Over when dying at `0`). Checkpoints save even screens `{0, 2, 4, 6, 8}` (`scroll_x = 0, 512, 1024, 1536, 2048`). On respawn, power-ups clear except cursor resets to `1` if it was non-zero.
- **Difficulty rank** (PRG `$9C45`): `clamp((weapon != 0) + options + (shield_hp > 0) + (stage > 0), 0, 7)`.
- **HUD coordinates** (PRG `$864E–$8730`):
  - Power-up boxes: `y = 212`, `x = 32, 64, 96, 128, 160, 192` (`32 × 8` each). Replaced by `1P  GAME OVER` at `(72, 212)` during Game Over.
  - Bottom row (`y = 220`): life icon `x = 24`, lives `x = 40` (tens at `32` if `≥ 10`), `1P` `x = 64`, 7-digit score `x = 88`, `HI` `x = 160`, 7-digit HI `x = 184`.
- **Codes:**
  - **Konami code** (while paused, PRG `$9793`): `U U D D L R L R B A` — grants Shield 5, Missile, Speed 1, 2 Options. Usable once at start (`konami_uses = 0`, allowed while `≥ 0`) plus `+1` per defeated boss.
  - **Continue** (for future title/Game Over screen): `D U B A B A B A B A`.

---

## 6. Stage 1 Progression, Enemies & Big Core

- **Scroll speed:** `0.5` px/frame (`$98EE`).
- **Milestones:**
  - `0` (`$0000`): Starfield, BGM `snd_bgm_stage_intro` (`$93`).
  - `1024` (`$0400`): Terrain, BGM `snd_bgm_stage1` (`$96`).
  - `3072` (`$0C00`): Scroll stops for twin volcanoes; BGM `snd_bgm_boss` (`$A5`) + `snd_sfx_volcano_rumble` (`$0F`). Duration = `[3, 3, 4, 4, 5, 5, 6, 6][rank] × 256` frames (PRG `$9A35`). Disables normal spawner.
  - `3328` (`$0D00`): Scroll stops for Big Core; BG palettes 2–3 blacked out (baked directly into `bg_stage1_part1.png`, verified pixel-exact against `ref_bg_0D00.png`).
  - `3359` (`$0D1F`): Post-boss scroll restarts `snd_bgm_stage_intro` (`$93`).
  - `3584` (`$0E00`): Stage 1 ends.
- **Spawns:** The ROM has 92 entries (PRG `$A7D0/$A602/$A662`). Step 8 currently projects the **61 basic air-enemy rows** (Fan, Garun, Jumper, Rugal) into `scr_init_game.gml`, retaining each row's scroll position, color, count, spawn delay, and vertical spacing. Ground-enemy rows are deferred to Steps 9–10. Wave-group capsule drops are wired when the complete spawner arrives in a later step. Explosions step every 6 frames.
- **Hidden bonuses** (invisible contact triggers, `snd_sfx_bonus_1up`):
  - `$29` (`5000` pts): `scroll_x = $05F0`, `y = $A4` (164).
  - `$27` (`1UP` if `floor(score / 1000) mod 10` is even): `scroll_x = $0A68`, `y = $60` (96).
  - Stage 1 → 3 warp flag (`global.warp_ready`, tracked for future stages): destroy 4 hatches while the thousands digit is even.
- **Enemy summary:**
  - **Garun (`$04`):** `vx = -2`, `vy = +2`, `g = 0.125` parabolic wave, 4f @ 7f.
  - **Fan (`$05`):** `vx = -2` until `x < 96`, loops at `(+1, ±2)` for 20f, exits `vx = +3`, 4f @ 7f.
  - **Jumper (`$06`):** `vx = -2`, `vy = -3`, `g = 0.125`, flips X on bounce 2 (PRG `$B200`), behind trees.
  - **Rugal (`$08`):** `vx = -1`, tracks player Y at `±0.5`, lunges `vx = -2` when aligned.
  - **Hatch (`$0F`/`$10`):** `32×32`, 5 HP, visually turns red at `dmg ≥ 3` (no capsule drop), `1000` pts, spawns 2 × 4 Rush enemies at `x ≤ 200` and `x ≤ 160` every 16f, behind trees.
  - **Rush (`$09`/`$0C`):** Floor rises 10f then until `y ≤ py`; ceiling descends 20f then until `y ≥ py`; then cruises `vx = -2`. 8f @ 4f. Behind trees.
  - **Dee-01 Turret (`$11`/`$12`):** Scrolls with terrain, 6 aim frames, behind trees.
  - **Ducker (`$07`/`$13`):** Enters from left (`x = 16`), walks right `+1`, stops 60f to aim/fire, retreats `-2`, behind trees.
  - **Volcano Rock (`$0A`):** Spawns every 4f from left (`x = 56`) / right (`x = 184`) craters at `y = 144` using the 64-nibble ROM pattern (`$C526`) and 16-entry trajectory table (`$C4F6`), with upward speed reduced by `-4` for rocks `0..9` and `-2` for rocks `10..29` (PRG `$C4A9`).
- **Enemy aimed bullets** (PRG `$BC10–$BCFF`): Speed `1.0 + (loop > 0 ? 0.5 : 0) + (rank ≥ 2 ? 0.25 : 0)` with Chebyshev normalization (`max(|vx|, |vy|) = spd`). Despawns at `x < 2`, `x ≥ 252`, `y < 8`, `y ≥ 196`, or solid terrain at `(x, y + 8)`.
- **Big Core** (PRG `$B850–$BB30`, `$B92F`):
  - Enters `vx = -1` to `x < 164` (retreats `+2` if player flies behind).
  - Tracks player Y (`y ∈ [24, 168]`) at `BC_VY[rank]`: `[1.0, 1.125, 1.25, 1.375, 1.5, 1.625, 1.75, 1.9375, 2.0]`.
  - Fires 4 horizontal lasers (`dx = 8, -8, -8, 8`, `dy = -15, -2, 10, 23`) every `BC_FIRE[rank]` (`[90, 80, 70, 60, 50, 40, 35, 35, 35]`f) at speed `BC_LSPD[rank]` (`[2.75..4.5]` step `0.25`).
  - Core phases: `0` red invulnerable, `1..4` cyan vulnerable, `5` red warning (vulnerable), `6` self-destruct (`0` pts).
  - Damage table `$B8EF`: 6 barrier metasprite states (`dmg = 0..5`). Hits `1..5` award `+500` pts + `snd_sfx_ducker_explode` (`$08`); `dmg ≥ 6` destroys Big Core for `+10,000` pts + `snd_sfx_boss_explode` (`$AC`) and increments `konami_uses`. (Missile deals `2` dmg to the core because `size_idx = 3 ≠ 0`.)

---

## 7. Verification Summary

- `tools/verify_extract.py` verified:
  - `assets/palette/fceux_default.pal` (192 bytes)
  - `stage1_playfield.png` (`3840 × 209`) and GMS 1.4-safe chunks (`2048 × 209` + `1792 × 209`)
  - **0-pixel mismatch** across all 6 live FCEUX reference screenshots (`$0080`, `$0400`, `$0600`, `$0900`, `$0C00`, `$0D00` — **311,744 / 311,744** unoccluded pixels exact after masking 2-frame OAM sprite bounds)
  - All 52 RGBA sprite strips, 7 tileset PNGs, and 20 44.1 kHz 16-bit mono PCM WAVs (7.36 MB total, zero clipping; loop points anchored to the first `$ED02` sounding frame via Konami sound-driver RAM trace `$B0–$F3` with exact integer NES-frame NTSC cycle lengths; intro+loop BGMs `$93`/`$96`/`$A5` include 60 NES frames / ~1.0 s of authentic loop-2 continuation past `loop_end` for overshoot-preserving GMS 1.4 seeking; `$0F` has no intro and loops natively across its trailing silence)
- Re-run anytime with:
  ```bash
  python3 tools/extract_assets.py   # or --audio-only / --skip-map / --skip-audio
  python3 tools/verify_extract.py
  ```
