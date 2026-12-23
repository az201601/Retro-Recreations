# World 1-1 Playable Course (GameMaker Studio 1.4.1760)

This folder contains a plain-GML recreation of the main World 1-1 route, from the spawn point through the flagpole and castle. It uses a scrolling 256x240 view, tile collision, running, variable-height jumps, interactive blocks, power-ups, enemies, lives, a timer, and a short course-clear sequence.

All implementation code is delivered as `.gml` text files. There are no `.gmx` files, project files, or additional image assets. The world tiles and enemy art are drawn from GML rectangles and ellipses. The existing title-screen package supplies the shared Mario and HUD sprites.

## Requirements

- GameMaker Studio 1.4.1760, targeting legacy GML.
- The title-screen package in `title_screen/` must be imported into the same project because the level reuses these existing resources:
  - `spr_mario_stand` -- one 16x16 image, origin `(0, 0)`.
  - `spr_smb_font` -- 64 subimages, each 8x8, imported from its horizontal strip.
  - `spr_coin` -- 4 subimages, each 8x8, imported from its horizontal strip.
  - `scr_draw_smb_text` -- the existing 8px-grid font helper.
- The room name `rm_world1_1`, which is also the target already used by `obj_title_Create.gml`.

## 1. Configure the room

Create or open `rm_world1_1` and set:

| Setting | Value |
|---|---:|
| Width | `3456` |
| Height | `240` |
| Speed | `60` |

The room must be at least 3456x240. `obj_world1_Create.gml` enables view 0 with a logical view of 256x240 and a 512x480 viewport (2x integer scaling). If your game window uses a different size, adjust `view_wport[0]` and `view_hport[0]` in that Create event while keeping the logical view at 256x240. The code draws the sky, scenery, ground and HUD itself.

## 2. Create the scripts

For every file in `world1_1/gml/` whose name starts with `scr_`, create a GMS script resource with the exact name before `.gml`, then paste the entire file into its code window.

These are the required script resource names:

- `scr_w1_draw_brick`
- `scr_w1_draw_bush`
- `scr_w1_draw_cloud`
- `scr_w1_draw_hill`
- `scr_w1_draw_tile`
- `scr_w1_hit_block`
- `scr_w1_hurt_player`
- `scr_w1_map_column`
- `scr_w1_map_hole`
- `scr_w1_map_pipe`
- `scr_w1_map_row`
- `scr_w1_map_set`
- `scr_w1_map_stairs`
- `scr_w1_solid_at`
- `scr_w1_spawn_enemy`
- `scr_w1_tile_at`

## 3. Create the objects and attach the events

Create each object with no assigned sprite. Keep the object visible so its Draw events run. Add the events listed below and paste the matching `.gml` file into an Execute Code action.

| Object | Events to add |
|---|---|
| `obj_world1` | Create, Step, Draw Begin, Draw, Clean Up |
| `obj_mario` | Create, Step, Draw |
| `obj_w1_enemy` | Create, Step, Draw |
| `obj_w1_item` | Create, Step, Draw |

Place exactly one `obj_world1` instance in `rm_world1_1` at `(0, 0)`. Do not place Mario, enemy, or item instances; the controller creates them after building the collision map.

## 4. Controls and gameplay

- Left / Right arrows: move.
- Space or Z: jump. Holding the key gives a higher jump.
- Shift or X: run faster.
- Enter: restart after Course Clear or Game Over.

The level includes three pits, pipes, brick/question/used blocks, a hidden 1-up block, a mushroom power-up, Goombas, Koopas and kickable shells. Small Mario loses a life on enemy contact; a mushroom lets him survive one enemy hit by shrinking. Pits and an expired timer always cost a life. Mario respawns at the start while lives remain.

Touching the flagpole starts a downward slide; Mario then walks automatically into the castle and the Course Clear panel appears. The timer starts at 400 seconds. Press Enter on either ending panel to restart the room.

## Notes and scope

- The course layout follows the main World 1-1 path and the local ROM's decoded object coordinates. Some scenery, enemy placements, art, and movement timings are approximations rather than a pixel-exact NES conversion.
- The pipes are solid route obstacles; this package does not implement the underground warp/World 1-2 subroom.
- Audio and two-player mode are not included in this level package.
- For sharp pixels, untick `Interpolate colours between pixels` in Global Game Settings > Windows > Graphics.
- Keep the `.gml` files ASCII when editing. Do not create or import a GameMaker project file as part of this package.
