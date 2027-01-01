# Scene 1 first-screen verification

**Date:** 2026-12-30

**Scope:** 1P Leonardo on the first 256×240 Scene 1 gameplay screen; the supplied ROM in this repository.

**Status:** first-screen assets and a standalone GML test room are implemented. This is not yet a complete gameplay recreation, and no live GameMaker Studio F5 validation has been performed.

## Method

- Ran the supplied `Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes` in a locally built, headless FCEUX 2.2.3 emulator.
- FCEUX identified the ROM payload as MD5 `d39b6d82cd08ccb83f26a66499277ddc` and CRC32 `a9217ea2`, matching `docs/EXTRACTION_NOTES.md`. The whole-file checksum includes the 16-byte iNES header and is intentionally different.
- Navigated the original title and character-select screens, then captured frames relative to the final character-select **A** press. The original gameplay transition was captured at **A+958**, immediately after the black frame at A+957.
- Used the instrumented render probe to decode the background buffer and reconstruct the player from OAM line buffers. `tools/extract/process_stage1_gameplay.py` checks the selected source frames against the captured screen pixels. Raw captures and temporary probe instrumentation are not committed.
- The three exported background plates come from `long_093`, `long_101`, and `long_109`. Their HUD and room pixels through `y=189` are identical; only the foreground fire region changes. Each fire plate lasts eight frames in the capture.

## Original gameplay observations

- Scene 1 gameplay is a **side-scrolling beat-’em-up**, with a top HUD and a playfield containing walls, a floor, and foreground fire. This milestone implements only the first fixed 256×240 screen; it does not implement the later scrolling screens.
- On the first visible player frame, the entering Leonardo's changed playfield pixels span **x=120–142, y=129–176** (23×48 pixels). This is a screen-space measurement of the visible entry sprite, not a claim about a GMS collision box.
- The D-pad moves horizontally and also moves the player vertically through the playfield's depth plane. Up/down is therefore not a jump control.
- A one-frame **A** press produces a jump arc. A one-frame **B** press produces the sword/attack animation and does not produce a jump.
- In an unobstructed left-movement capture, horizontal motion was approximately one screen pixel per frame, with animation frames affecting the exact cadence. Later captures can be affected by enemy contact and knockback, so those later frames are not used as clean physics measurements.
- A controlled continuous-walk capture from idle confirms the walking draw sequence: frame 1 is idle; frames 2–9 use `walk_0`; frames 10–17 use `walk_1`; frames 18–25 use `walk_2`; frames 26–33 use `walk_1`; then the four-phase cycle repeats. Each pose holds for eight frames. In that capture, the headless probe's RAM animation state advances one frame before the visible sprite, so this sequence is based on screen pixels rather than RAM alone. Stop/start transition poses need separate validation.
- The same capture confirms the existing attack timing: four idle frames, three `attack_0` frames, four `attack_1` frames, seven `attack_2` frames, then idle on frame 19 after the press. No attack timing change was needed.
- The early jump-preparation sequence and landing transition do not yet have a validated pose mapping in the current atlas. The later jump ball poses are present, but the current jump Draw mapping remains provisional; do not treat those later pose checks as full jump validation.

## ROM combat trace used by the prototype

The following observations come from the instrumented FCEUX run of the supplied
ROM. They are source analysis, not a GameMaker runtime validation.

- Object 0's HP is at `$568` and starts at `$3C` (60). The soldier attack record
  at `$E32C` contains `00 18 F0 18 0E 01 41 08`; byte 6 is `$41`. The routine at
  `$EBA1` uses its low nibble as damage (`1`) and its high nibble as reaction
  (`4`). A sampled hit changes HP from `$3B` to `$3A` and sets reaction `$57A=4`.
- `$EC0D–$EC13` adds that damage (`$0E`) to the per-object accumulator at
  `$0091,Y`. This is a **damage accumulator, not a hit counter**. In the capture,
  six 1-damage hits bring it to `6`; the hit at global frame `1844` then resets
  it to `0` and selects the knockback response. The earlier frame-`1628` hit is
  a normal-hit observation only and must not be generalized to every `$E32C`
  hit.
- Reaction `4` dispatches through `$8A74/$8A85`, `$CC98`, and `$8B4F`. The
  attacker-state dispatch at `$85` selects `$8B61` for state `0`, `$8CA0` for
  state `1`, and `$8CA9` for state `2`. The sixth-damage setup sets state `2`;
  the following frame enters `$8CA9` and integrates the fixed-point motion at
  `$8D3F`. The observed positions then change over multiple frames, unlike the
  sampled ordinary hit.
- `$0448` is an animation-delay counter, not a knockback field. The capture's
  fixed-point fields and collision-dependent reversal are not fully decoded;
  the GML arc is intentionally an approximation.

## Exported first-screen assets

| Asset | Contents |
|---|---|
| `assets/graphics/stage1_gameplay/bg_stage1_screen1_0.png` … `_2.png` | Three clean 256×240 background/HUD/fire plates |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_right.png` | Right-facing Leonardo atlas: 11 cells, each 80×80 |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_left.png` | Left-facing Leonardo atlas with the same cell layout |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_moves_right.png` | Right-facing special/kick atlas: six 128×80 cells |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_moves_left.png` | Left-facing special/kick atlas with the same cell layout |
| `assets/graphics/stage1_gameplay/manifest.json` | Original cell anchor, source frames, offsets, and background provenance |
| `assets/graphics/stage1_gameplay/moves_manifest.json` | Special/kick cell anchor, source frames, and offsets |
| `assets/graphics/stage1_gameplay/spr_stage1_enemy_right.png` … `spr_stage1_enemy_left.png` | Two directional soldier atlases, twelve 80×80 cells each |
| `assets/graphics/stage1_gameplay/enemy_manifest.json` | Enemy source frames, part ownership, anchors, and pixel-validation totals |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_states_left.png` | Left-facing hold/hit state composites: three 80×80 cells (`hold_0`, `hold_1`, `hit`) |
| `assets/graphics/stage1_gameplay/player_states_manifest.json` | Object-0 writer provenance, part records, anchors, and pixel-validation totals |
| `assets/graphics/stage1_gameplay/palette_nes.txt` | The 64-entry FCEUX palette used by the extractor |

The original atlas anchor is `(40,64)` in each 80×80 cell. Frame order is idle, three walk poses, four jump poses, and three attack poses. The separate moves atlas uses 128×80 cells with anchor `(64,64)`: special ready, raised, extended, recovery, kick ready, and jump kick. Left moves cells are horizontal mirrors of the validated right-facing sources; left idle/walk cells come from the corresponding left-facing captures.

The separate state sheet uses the same `(40,64)` anchor and contains only left-facing sources. Its three frames have **1,640 / 1,640 opaque pixels screen-verified**, with zero occluded and zero unverified pixels. Object-0 writer records, rather than fixed OAM slots, establish ownership; overlapping parts are composited by per-line fetch order. The sampled state-`81` frame reuses the hit image, so no distinct knockback pose or right-facing state capture is claimed. The standalone player prototype uses these left-facing cells for hurt/knockback when facing left; right-facing hurt falls back to the original atlas. The sheet establishes artwork provenance, not the ROM's combat rules.

## Controls in the standalone GML test room

| Input | Action |
|---|---|
| P1: arrow keys | Move left/right and through the depth plane |
| P1: `Z` | Jump (NES A semantics) |
| P1: `X` | Normal ground attack (NES B semantics) |
| P1: `Z + X` together | Special attack; near-simultaneous presses in either order are accepted during the combo window |
| P1: `Z`, then `X` + direction while airborne | Delayed jump kick; left/right selects its direction |
| P2: `A`/`D`, `W`/`S` | Move left/right and through the depth plane |
| P2: `Q` / `E` | Jump / normal attack |
| P2: `Q + E` together | Special attack |
| P2: `Q`, then `E` + direction while airborne | Delayed jump kick |
| `F1` | Toggle the standalone 1P/2P test mode |
| `F2` | Reset both player anchors |
| `Esc` / `Backspace` | Return to `rm_title` |

The special combo window is intentionally more forgiving than the ROM's narrow early window: either button order is accepted through delay 12, while delay 13 and later remains on the jump-kick path. Exact same-frame ground A+B is handled as the special in this GML test room.

The old generic three-platform layout and character-select portraits are no longer used by these events.

## Validation performed

- The gameplay processor completed with all selected source-frame checks passing: no missing sprite pixels, no mismatched reconstructed sprite pixels, and no unexplained pixels inside the checked sprite rectangles.
- All three exported backgrounds are 256×240. The original right/left atlases remain 880×80 RGBA images with 11 transparent-padded cells; the separate right/left moves atlases are 768×80 RGBA images with six transparent-padded cells.
- Static GML delimiter, asset-dimension, original-atlas preservation, moves-cell, combo-timing-model, and `git diff --check` checks passed.
- These are source/asset and timing-model checks, **not** a GameMaker Studio runtime test. The GMS 1.4.1760 F5 test remains pending.

## Remaining work for this screen

- Full enemy AI, complete combat hit detection, ROM-exact knockback, dynamic score/health HUD values, and screen-specific audio. A directional enemy atlas, a simplified standalone enemy prototype, and an approximate player hurt/knockback response are now included; see `docs/STAGE1_ENEMY.md`.
- Exact collision/depth bounds beyond the controlled captures, fixed-point movement/depth steering during jumps, stop/start transition poses, and early-jump/landing pose validation (including any required atlas additions).
- The transition from this fixed first screen to the next screen; later screens have not been started.
- Separate 2P gameplay verification and the live GMS F5 import/test.
