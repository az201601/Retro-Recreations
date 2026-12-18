# GameMaker Studio 1.4.1760 Import Guide (Incremental — Stage 1)

We are building Stage 1 **one small, runnable step at a time** so you can test each layer in GMS 1.4.1760 before adding the next. All extracted ROM assets remain ready under `assets/`, and `gml/` contains **only** the exact scripts and object events needed for the active step (zero missing resource references).

No `.project.gmx` or `.gmx` files are included — create the project yourself in GMS 1.4.1760 and add each resource with the exact case-sensitive name below.

---

## Stage 1 Roadmap

- [x] **Step 1:** Project setup, `256×240` crisp viewport, and scrolling Stage 1 map (`bg_stage1_*` + foreground trees)
- [x] **Step 2:** Bottom HUD bar (`y = 209..239`) & Pause (`Enter`)
- [ ] **Step 3 (current):** Audio & verified seamless looping (4 looping tracks, pause chime, Stage 1 music transitions)
- [ ] **Step 4:** Vic Viper player ship movement, banking, and thruster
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

---

## Step 3 — Audio & Verified Seamless Looping

*(Only add/update the items below — leave all Step 1–2 backgrounds, sprites, `scr_draw_hud`, `obj_fg_trees`, and `obj_game`'s `Create`/`Step`/`Draw`/`Draw GUI` events untouched.)*

### 1. Import 5 Sounds (`Sounds`)

Import these 5 WAVs from `assets/audio/` (44.1 kHz, 16-bit mono PCM; **exact case-sensitive names**):
- In **Global Game Settings → General**, keep **Use New Audio Engine** enabled (default in GMS 1.4.1760).
- On **each sound's properties**, set **Attributes → Uncompressed - Not Streamed**, **Mono**, **44100 Hz**, **16 Bit** (streaming/OGG can add seek delay at loop points).
- The 3 intro+loop BGMs contain **intro + 1 full loop + 60 NES frames (~1.0 s) of loop-2 continuation** so `scr_fx_step()` wraps cleanly without cutting off a note or drifting. `snd_sfx_volcano_rumble` has no intro and loops natively across its trailing silence.

| GMS Name | File | Duration | Loops | Loop Start (s) | Loop End (s) |
| --- | --- | ---: | --- | ---: | ---: |
| `snd_bgm_stage_intro` | `assets/audio/bgm_stage_intro.wav` | 30.816 s | Yes (+60f tail) | `12.778957` | `29.817574` |
| `snd_bgm_stage1` | `assets/audio/bgm_stage1.wav` | 28.952 s | Yes (+60f tail) | `7.188163` | `27.953968` |
| `snd_bgm_boss` | `assets/audio/bgm_boss.wav` | 8.686 s | Yes (+60f tail) | `1.297868` | `7.687347` |
| `snd_sfx_volcano_rumble` | `assets/audio/sfx_volcano_rumble.wav` | 2.496 s | Yes (native) | `0.000000` | `2.495896` |
| `snd_sfx_pause` | `assets/audio/sfx_pause.wav` | 0.683 s | No | — | — |

*(The other 15 one-shot WAVs in `assets/audio/` will be imported in the later steps that first use them — you don't need them yet.)*

### 2. Add 2 New Scripts & Update 3 Scripts (`Scripts`)

- **New:**
  - `scr_play_bgm` (`gml/scripts/scr_play_bgm.gml`)
  - `scr_fx_step` (`gml/scripts/scr_fx_step.gml`)
- **Replace contents:**
  - `scr_constants` (`gml/scripts/scr_constants.gml`)
  - `scr_init_game` (`gml/scripts/scr_init_game.gml`)
  - `scr_game_step` (`gml/scripts/scr_game_step.gml`)

### 3. Add 1 Event to `obj_game`

- Open `obj_game` → **Add Event → Other → Game End** → **Execute a piece of code**, and paste `gml/objects/obj_game/Game_End.gml`.

### Step 3 Test Checklist (press **F5**)

- *Beginning of the History* (`snd_bgm_stage_intro`) starts immediately on launch.
- Press **3** *(temporary Step 3 helper — freezes scrolling and cycles tracks so you can listen to each loop as long as you want)*:
  1. **1st press:** Stage 1 BGM (`snd_bgm_stage1`) — verify it loops seamlessly past `~28.0 s` back to `~7.2 s` (does **not** replay the opening intro).
  2. **2nd press:** Boss BGM + Volcano Rumble (`snd_bgm_boss` + `snd_sfx_volcano_rumble`) — verify both loop cleanly (`snd_bgm_boss` wraps every `6.39 s` after its `1.30 s` rising intro; rumble repeats smoothly every `2.50 s` with zero click).
  3. **3rd press:** Boss BGM solo (`snd_bgm_boss`) — listen to several loops of *Aircraft Carrier* alone; confirm the beat stays steady with no cut-off final note or missed downbeat.
  4. **4th press:** Intro BGM (`snd_bgm_stage_intro`) — verify it loops cleanly past `~29.8 s` back to `~12.8 s` without restarting the intro arpeggio.
- Press **Enter** while music (or boss + rumble) is playing: pauses both cleanly and plays the pause chime; press **Enter** again to resume from the exact same spot.
- Press **R** to reset back to scrolling from `0` (even while paused — verify no duplicate/stuck audio).
- Hold **Tab** to scroll across the stage and confirm automatic transitions: Intro (`$93`) → fades out (`768` as terrain enters from the right) → Stage 1 *Challenger 1985* (`1024`, once terrain fills the screen) → fades out (`2816`) → Boss + Rumble (`3072`) → Rumble stops (`3328`) → Intro returns (`3359`).
