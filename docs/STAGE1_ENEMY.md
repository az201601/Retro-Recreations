# Scene 1 enemy extraction and prototype

**Date:** 2027-01-01

**Scope:** the soldier object traced as object 7 on the first 256×240 Scene 1
screen, plus a standalone GameMaker test-room prototype. This is not a complete
ROM AI or combat implementation.

## Source validation

The supplied ROM was run in the locally instrumented FCEUX build. Object 7's
sprite records were captured at `$CE71`/`$CF6D`, and the OAM writer was checked
at `$CFEA` (the same physical bank is visible at `$8FEA` in the writer window).
The records contain a count followed by four-byte `(data_y,tile,attr,data_x)`
parts.

A capture frame `t` displays the object-7 record generated at trace frame
`t-1`; this one-frame distinction is required when comparing RAM dumps with
rendered frames. The writer arithmetic was verified directly:

- OAM Y is `data_y + object_y` modulo 256.
- With orientation `0x00`, OAM X is `data_x + object_x` modulo 256.
- With orientation `0x40`, the writer applies `EOR #$FF`, `SBC #7`, and then
  adds object X.
- The attribute is the record attribute XOR the orientation flags, with the
  writer's additional flip handling left to the PPU capture.

The temporary alignment checker matched every predicted part to the
per-scanline OAM shadow. OAM slots change between frames, so slots are not used
as permanent object ownership. The final atlas extraction rejects unmatched
parts, inconsistent per-line shadows, clipping, occluded source pixels, and
unverified pixels.

Directional attack and death sources were captured with a temporary orientation
override at the renderer's object-setup point. This only supplied the opposite
directional view of the same ROM records; it did not modify the ROM or commit a
patch to the emulator. The override captures are identified in
`assets/graphics/stage1_gameplay/enemy_manifest.json`.

## Exported atlas

`assets/graphics/stage1_gameplay/spr_stage1_enemy_right.png` and
`spr_stage1_enemy_left.png` are each **960×80 RGBA**, containing twelve 80×80
cells in this order:

1. `walk_0`
2. `walk_1`
3. `walk_2`
4. `jump_0`
5. `jump_1`
6. `attack_0`
7. `attack_1`
8. `hurt`
9. `death_0` (body)
10. `death_1`
11. `death_2`
12. `death_3` (explosion)

The common cell anchor is **`(40,63)`**. The manifest records each direction's
source capture/frame, trace frame, animation ID, orientation, object anchor,
part list, and measured `dx`/`dy`. Raw captures and trace logs remain outside
Git.

The final extraction exported **24 directional frames** (12 per direction) with:

- **10,774 / 10,774 opaque pixels screen-verified**
- **0 occluded pixels**
- **0 unverified pixels**
- **0 rejected frames**
- **0 clipped cells**

These are source/asset checks, not a GameMaker runtime test.

## GML prototype

`obj_stage1_enemy` uses the following state machine:

| State | Behavior |
|---|---|
| Ground | Simple approach to P1, walk animation, close-range attack pose |
| Jump | Short prototype arc using the two extracted jump poses |
| Attack | `attack_0` for 9 frames, `attack_1` for 10 frames |
| Hurt | 22 frames with a short knockback |
| Death | Static body cell for 58 frames, then three 6-frame explosion stages, then removal; falling motion is not fully reproduced |

The test controller creates one enemy at `(176,176)` and uses P1 as its target.
P1's normal attack can remove one HP per attack when the simple range/facing
check passes. The enemy has four HP. Its own attack now queues one damage point
for P1 in a standalone nine-to-twelve-frame hit window. The player has 60 HP,
uses the ROM-observed six-damage accumulator threshold, and enters an approximate
hurt/knockback state. Full ROM AI, collision/depth rules, exact knockback
physics, and complete two-sided combat remain unfinished.

The standalone room uses `F2` to reset the players and enemy and `F3` to toggle
the enemy prototype. These are test controls, not ROM controls.

## Player combat prototype

`obj_stage1_player` now has HP and a damage accumulator. Ordinary queued damage
plays an eight-frame left-facing hold/hit response; six accumulated damage
points select a 46-frame approximate knockback arc and reset the accumulator.
The enemy queues damage rather than modifying the player directly, so object
Step order does not determine whether the hit is applied. These timings and the
arc are standalone choices, not claims of ROM-exact recovery or collision
behavior. The left-facing state sheet is used for hurt/knockback art; there is
no validated right-facing state sheet, so that direction falls back to the
original atlas.

## Validation still required

- Import both enemy atlases as single transparent images with interpolation
  off and paste the three `obj_stage1_enemy` events.
- Run `rm_stage1_test` in GameMaker Studio 1.4.1760 and verify drawing anchors,
  direction selection, state timing, hit detection, player hurt/knockback,
  death removal, and F2/F3.
- Do not treat the prototype as validation of the ROM's complete enemy AI or
  combat system.
