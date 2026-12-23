# World 1-1 Playable Course (GameMaker Studio 1.4.1760)

This folder contains a plain-GML recreation of the main World 1-1 route, from the spawn point through the flagpole and castle. It uses a scrolling 256x240 view, tile collision, running, variable-height jumps, interactive blocks, power-ups, enemies, lives, a timer, and a short course-clear sequence.

The world art is no longer procedurally drawn from rectangles: `assets/` contains palette-correct 8x8 CHR sprite strips decoded from the local SMB ROM, plus composed Goomba, Koopa, and mushroom sprites. Ground, bricks, question/used blocks, pipes, hills, clouds, and bushes are drawn from those original pixels. The flagpole/pennant and castle doorway are still simple GML geometry; the castle masonry uses the original brick CHR tile. Gameplay, collision, and room setup remain plain GML. There are no `.gmx` files or project files. The existing title-screen package supplies the shared Mario and HUD sprites.

The included PNGs are ready to import. To regenerate them from the local ROM, use `.venv/bin/python tools/export_world1_assets.py` (Pillow and the rebuilt `tools/emu/fceux` binary are required). Run `.venv/bin/python tools/verify_world1_assets.py` to compare all eight 256-frame CHR atlases and composed enemy/item sprites to the ROM data; the opening ground, hill, bush, cloud, brick, question, used-block, and pipe references are verified with zero pixel differences against fresh FCEUX frames.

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

## 2. Import the ROM-derived world sprites

Import the PNGs in `world1_1/assets/` into the same GMS project as the title-screen resources. Use the exact resource names below. In the Sprite Editor, use **File > Create from Strip** for each PNG, keep **Transparent** on and **Smooth edges** off, set the origin to **Top Left (0, 0)**, and use no offsets, spacing, or separation.

### Four required 8x8 background CHR palette strips

Each required BG PNG is `2048x8`: 256 horizontal cells, one 8x8 subimage per original CHR tile ID (`0x00` through `0xFF`). For each file, set **Number of images = 256**, **Images per row = 256**, **Image width = 8**, and **Image height = 8**.

- `spr_w1_bg_pal0` through `spr_w1_bg_pal3` -- original background CHR tiles in BG palettes 0-3; these four resources are referenced by the GML.

The package also exports `spr_w1_obj_pal0` through `spr_w1_obj_pal3`, four optional `2048x8` raw sprite-CHR strips in OBJ palettes 0-3. They are not needed by the supplied GML because the required Goomba, Koopa, and mushroom sprites below are already composed from those ROM tiles. Import these four optional strips with the same 256-frame settings only if you want the raw sprite atlas available in your project.

### Three composed 16x16 sprite strips

Each of these PNGs is `32x16`, with two horizontal `16x16` frames. Set **Number of images = 2**, **Images per row = 2**, **Image width = 16**, and **Image height = 16**.

| GMS resource name | PNG | Frame 0 | Frame 1 |
|---|---|---|---|
| `spr_w1_goomba` | `spr_w1_goomba.png` | Faces right | Faces left |
| `spr_w1_koopa` | `spr_w1_koopa.png` | Faces right | Faces left |
| `spr_w1_mushroom` | `spr_w1_mushroom.png` | Red power-up | Green 1-Up |

The palette strips preserve the original NES colors and use transparent pixels for CHR color index 0. The manifest at `world1_1/assets/manifest.json` records the source tile IDs and tile-to-palette mapping used by the GML.

## 3. Create the scripts

For every file in `world1_1/gml/` whose name starts with `scr_`, create a GMS script resource with the exact name before `.gml`, then paste the entire file into its code window.

These are the required script resource names:

- `scr_w1_draw_bg_chr`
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

## 4. Create the objects and attach the events

Create each object with no assigned sprite. Keep the object visible so its Draw events run. Add the events listed below and paste the matching `.gml` file into an Execute Code action.

| Object | Events to add |
|---|---|
| `obj_world1` | Create, Step, Draw Begin, Draw, Clean Up |
| `obj_mario` | Create, Step, Draw |
| `obj_w1_enemy` | Create, Step, Draw |
| `obj_w1_item` | Create, Step, Draw |

Place exactly one `obj_world1` instance in `rm_world1_1` at `(0, 0)`. Do not place Mario, enemy, or item instances; the controller creates them after building the collision map.

## 5. Controls and gameplay

- Left / Right arrows: move.
- Space or Z: jump. Holding the key gives a higher jump.
- Shift or X: run faster.
- Enter: restart after Course Clear or Game Over.

The level includes three pits, pipes, brick/question/used blocks, a hidden 1-up block, a mushroom power-up, Goombas, Koopas and kickable shells. Small Mario loses a life on enemy contact; a mushroom lets him survive one enemy hit by shrinking. Pits and an expired timer always cost a life. Mario respawns at the start while lives remain.

Touching the flagpole starts a downward slide; Mario then walks automatically into the castle and the Course Clear panel appears. The timer starts at 400 seconds. Press Enter on either ending panel to restart the room.

## Notes and scope

- The course layout, scenery positions, enemy placements, and movement timings are still approximations rather than a pixel-exact NES conversion. The terrain, blocks, pipes, clouds, hills, bushes, Goomba/Koopa sprites, and mushroom art are decoded from the original ROM CHR and palettes.
- The flagpole/pennant and castle doorway remain simple GML drawing; the castle masonry uses the original brick CHR graphic.
- The pipes are solid route obstacles; this package does not implement the underground warp/World 1-2 subroom.
- Audio and two-player mode are not included in this level package.
- For sharp pixels, untick `Interpolate colours between pixels` in Global Game Settings > Windows > Graphics.
- Keep the `.gml` files ASCII when editing. Do not create or import a GameMaker project file as part of this package.
