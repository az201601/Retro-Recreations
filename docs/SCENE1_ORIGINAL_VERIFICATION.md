# Scene 1 original-ROM verification

**Date:** 2026-12-30
**Scope:** 1P Leonardo gameplay; the supplied ROM in this repository.
**Result:** the current Scene 1 movement prototype is **not an accurate
recreation of the original gameplay**. It remains a generic movement test.

## Method

- Ran the supplied `Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes`
  in a locally built, headless FCEUX 2.2.3 emulator.
- FCEUX identified the ROM payload as MD5 `d39b6d82cd08ccb83f26a66499277ddc`
  and CRC32 `a9217ea2`, matching `docs/EXTRACTION_NOTES.md`. The whole-file
  checksum includes the 16-byte iNES header and is intentionally different.
- Navigated the original title and character-select screens, then captured
  frames relative to the final character-select **A** press. The original
  gameplay transition was captured at **A+958**, immediately after the black
  frame at A+957.
- Ran separate controlled input captures for left, right, up, down, **A**, and
  **B**. Player-colored screen pixels were measured frame by frame. Temporary
  captures and the temporary Lua capture scripts were kept outside the Git
  working tree; no raw captures are committed.
- This was an original-ROM comparison, **not** a GameMaker Studio runtime test.
  The GMS prototype still requires the separate GMS 1.4.1760 F5 validation
  described in `docs/STEP_BY_STEP_GMS.md`.

## Original gameplay observations

- Scene 1 gameplay is a **side-scrolling beat-’em-up**, with a top HUD and a
  playfield containing walls, a floor, and foreground fire. It is not the
  prototype's single-screen arrangement of three one-way platforms.
- On the first visible player frame, the entering Leonardo's changed playfield
  pixels span **x=120–142, y=129–176** (23×48 pixels). This is a screen-space
  measurement of the visible entry sprite, not a claim about a GMS collision
  box.
- The D-pad moves horizontally and also moves the player vertically through
  the playfield's depth plane. Up/down is therefore not a jump control.
- A one-frame **A** press produces a jump arc. A one-frame **B** press produces
  the sword/attack animation and does not produce a jump.
- In an unobstructed left-movement capture, horizontal motion was approximately
  one screen pixel per frame, with animation frames affecting the exact cadence.
  Later captures can be affected by enemy contact and knockback, so those later
  frames are not used as clean physics measurements.

## Comparison with the current prototype

| Aspect | Original ROM observation | Current prototype |
|---|---|---|
| Game structure | Side-scrolling beat-’em-up with HUD and depth plane | Single-screen platform test; no HUD, enemies, or combat |
| Player presentation | Visible entry pixels span approximately 23×48 | Character-select portrait scaled to a 24×24 box |
| Layout | Original walls/floor/playfield; no verified three-platform layout | Ground at `y=208` and platforms at `y=152`/`y=96` |
| Horizontal/depth movement | D-pad left/right plus up/down depth movement | P1 arrows and P2 A/D only; no depth movement |
| Jump | **A** | P1 `Z`/`X`; P2 `W`/`S` |
| Attack | **B** sword/attack animation | Not implemented |

The lack of enemies, combat, and HUD was an intentional limitation of the
original prototype request. The layout and control differences above are not
just omitted features: they mean the current movement prototype should not be
represented as original-accurate.

## Remaining verification

- Compare 2P gameplay separately; this report's controlled measurements are 1P.
- Revise the prototype if original-accurate movement is required.
- Import the events into GMS 1.4.1760 and perform the live F5 test. Neither the
  ROM captures nor the Python physics model substitute for that test.
