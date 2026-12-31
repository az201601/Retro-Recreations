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

## Exported first-screen assets

| Asset | Contents |
|---|---|
| `assets/graphics/stage1_gameplay/bg_stage1_screen1_0.png` … `_2.png` | Three clean 256×240 background/HUD/fire plates |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_right.png` | Right-facing Leonardo atlas: 11 cells, each 80×80 |
| `assets/graphics/stage1_gameplay/spr_stage1_leo_left.png` | Left-facing Leonardo atlas with the same cell layout |
| `assets/graphics/stage1_gameplay/manifest.json` | Cell anchor, source frames, offsets, and background provenance |
| `assets/graphics/stage1_gameplay/palette_nes.txt` | The 64-entry FCEUX palette used by the extractor |

The atlas anchor is `(40,64)` in each 80×80 cell. Frame order is idle, three walk poses, four jump poses, and three attack poses. Left jump/attack cells are horizontal mirrors of the validated right-facing source sprites; left idle/walk cells come from the corresponding left-facing captures.

## Controls in the standalone GML test room

| Input | Action |
|---|---|
| P1: arrow keys | Move left/right and through the depth plane |
| P1: `Z` | Jump (NES A semantics) |
| P1: `X` | Attack (NES B semantics) |
| P2: `A`/`D`, `W`/`S` | Move left/right and through the depth plane |
| P2: `Q` / `E` | Jump / attack |
| `F1` | Toggle the standalone 1P/2P test mode |
| `F2` | Reset both player anchors |
| `Esc` / `Backspace` | Return to `rm_title` |

The old generic three-platform layout and character-select portraits are no longer used by these events.

## Validation performed

- The gameplay processor completed with all selected source-frame checks passing: no missing sprite pixels, no mismatched reconstructed sprite pixels, and no unexplained pixels inside the checked sprite rectangles.
- All three exported backgrounds are 256×240; both atlases are 880×80 RGBA images with 11 transparent-padded cells.
- Static delimiter and asset-dimension checks passed, and `git diff --check` passed.
- These are source/asset checks, **not** a GameMaker Studio runtime test. The GMS 1.4.1760 F5 test remains pending.

## Remaining work for this screen

- Enemy sprites/AI, combat hit detection, knockback, dynamic score/health HUD values, and screen-specific audio.
- Exact collision/depth bounds beyond the controlled captures, fixed-point movement/depth steering during jumps, stop/start transition poses, and early-jump/landing pose validation (including any required atlas additions).
- The transition from this fixed first screen to the next screen; later screens have not been started.
- Separate 2P gameplay verification and the live GMS F5 import/test.
