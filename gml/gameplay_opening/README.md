# AREA 1 / ROUND 1 — opening gameplay slice (GMS 1.4)

This transfer kit continues the title and AREA/ROUND introduction; it is
**not a GameMaker project or a complete level**. It draws the original forest
opening and initial HUD/egg, animates the player, accepts left/right and jump,
and scrolls through a small, deliberately bounded part of the first screen.

## Import and wire up

Use the existing 256×240, 60 FPS title room, with views disabled and
nearest-neighbor/integer scaling. Import these `assets/gameplay_opening/`
images as sprites with transparency retained, origin **(0, 0)**:

| Sprite resource | File | Import |
|---|---|---|
| `spr_opening_background` | `spr_opening_background.png` | One 128×240 image |
| `spr_opening_hud` | `spr_opening_hud.png` | One 256×56 image |
| `spr_opening_egg` | `spr_opening_egg.png` | One 16×17 image |
| `spr_opening_idle` | `spr_opening_idle_strip.png` | Two horizontal 32×32 subimages |
| `spr_opening_walk_right` | `spr_opening_walk_right_strip.png` | Four horizontal 32×32 subimages |
| `spr_opening_walk_left` | `spr_opening_walk_left_strip.png` | Four horizontal 32×32 subimages |
| `spr_opening_jump` | `spr_opening_jump.png` | One 32×32 image |

For each strip, use zero spacing and zero offsets. The image
`gameplay_opening_reference.png` is only a visual reference. Do not import it.

Create `obj_gameplay_opening`, with no assigned sprite, and copy the files
below into its events:

| Event | File |
|---|---|
| Create | `obj_gameplay_opening_create.gml` |
| Alarm → Alarm 0 | `obj_gameplay_opening_alarm0.gml` |
| Step → Step | `obj_gameplay_opening_step.gml` |
| Draw → Draw | `obj_gameplay_opening_draw.gml` |

Then **replace** `obj_area_intro`'s User Defined Event 0 with
`gml/area_intro/obj_area_intro_user0.gml`. It creates the new controller and
destroys the intro. The updated event references `obj_gameplay_opening`, so
create that object before running. Do not place either object in the room;
the existing title-to-intro handoff creates them. If this is a fresh import,
follow `gml/title/README.md` and `gml/area_intro/README.md` too.

After the title and intro, use **Left/Right** or controller D-pad to move;
**Space**, **Z**, or gamepad face button 1 jumps. The first gameplay screen
starts with two backdrop-only frames before the player and HUD appear.

## Current boundary and fidelity

- This slice stops at camera offset 64 (player world x 152). That boundary is
  temporary; it is **not** a wall in the original game. The camera does not
  move backwards, as observed in a short right-then-left capture.
- The opening egg is visual only; weapon/power-up interactions, fruit,
  enemies, collision, health loss, death, score updates, pause, and later
  terrain are **not implemented**. The HUD stays at its starting values.
- Stage music and jump/other sound effects are **not yet included**. This
  slice is silent after the title music stops.
- Player acceleration, deceleration, turning, walking pose timing and movement
  with a jump are **approximations**, not a frame-accurate physics recreation.
  The stationary jump offsets and initial idle poses were measured from FCEUX.
  Gamepad mapping should be checked on the target controller.

## Regeneration and verification

With Pillow and the built XRGB8888 FCEUX core, run:

```sh
python3 tools/fceux/extract_gameplay_opening.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_gameplay_opening.py "Hudson's Adventure Island (USA).nes"
```

The extractor **overwrites** the opening assets. The verifier reconstructs
seven initial/idle frames, 32 stationary-jump frames, and eight walking-pose
frames from the extracted layers and compares each against FCEUX. It does not
test movement physics, scrolling,
input, sound or execute GML. Test the imported code and event ordering in
GameMaker Studio 1.4.1760; this environment cannot run the GMS runtime.
