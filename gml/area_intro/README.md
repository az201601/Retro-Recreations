# AREA 1 / ROUND 1 introduction — GMS 1.4

This transfer kit continues the title-screen kit. It is **not a GameMaker
project**. It implements the first new-game AREA/ROUND screen, then hands off
to the limited gameplay opening slice in `gml/gameplay_opening/README.md`. The
attract/demo sequence is not implemented.

## Import

Use the existing 256×240 title room with room speed 60, views disabled,
nearest-neighbor/integer scaling, and a 256×240 application surface. The
intro is created in the **same room**; do not place it in the room manually.
Import these sprites with transparency retained and origin (0, 0):

| GameMaker resource | File in `assets/area_intro/` | Import |
|---|---|---|
| `spr_area_intro_partial` | `spr_area_intro_partial.png` | Single 256×240 image |
| `spr_area_intro_art` | `spr_area_intro_art.png` | Single 256×240 image |
| `spr_area_intro_player` | `spr_area_intro_player_strip.png` | **Four horizontal 32×32 subimages**, zero spacing/offset |

`area_intro_reference.png` is a reference image, not a sprite to import. No
new sound resource is required: there is no separate intro jingle in the
observed sequence.

First import `obj_gameplay_opening` and its sprites using
`gml/gameplay_opening/README.md`; the handoff below references it.
Create an object named `obj_area_intro`, with no assigned sprite, and copy
these files to its events:

| Event | Code file |
|---|---|
| Create | `obj_area_intro_create.gml` |
| Alarm → Alarm 0 | `obj_area_intro_alarm0.gml` |
| Draw → Draw | `obj_area_intro_draw.gml` |
| Other → User Defined 0 | `obj_area_intro_user0.gml` |

Finally, **replace** `obj_title`'s User Defined Event 0 with the updated
`gml/title/obj_title_user0.gml`. It creates the intro and destroys the title
object. The other title events do not need to change. If you have not yet
imported the title kit, follow `gml/title/README.md` as well. The updated
title event references `obj_area_intro`, so import that object before building.

Press Enter or gamepad Start on the finished title screen. The intro plays
and hands off to the opening gameplay controller. The existing title User
Defined Event 1 remains the separate demo placeholder. See the gameplay
README for controls and important limitations.

## Behavior and limits

Following a Start press on the settled title, this uses the emulator-observed
sequence:

| Local frame | Screen |
|---|---|
| 0 | Black handoff frame |
| 1–2 | AREA, ROUND, and multiplication sign, with no numbers |
| 3–122 | Full screen; character animation changes every 5 frames |
| 123–151 | Black |
| 152 | Gameplay opening handoff |

Start, Select, A and B did not skip the introduction in the tested run. The
new intro deliberately ignores input. FCEUX plays no separate jingle here;
the original has a short decaying audio-filter tail after the title music is
stopped. The existing title kit cuts its recorded music at the transition,
so that subtle tail is **not reproduced exactly**. Stage music begins at the
original gameplay handoff and is not included in the opening slice yet.

The displayed AREA **1**, ROUND **1**, score **00**, HUD counter **2**, health
bar and **× 3** are captured graphics for a fresh game, not yet dynamic.
Later rounds, scores, lives and health will need to be driven by game state;
this kit does not claim to implement them. The graphics and timing use the
supplied USA ROM and the FCEUX default palette. The core reports about
60.0998 FPS, whereas a 60 FPS GMS room runs slightly slower.

## Verification and regeneration

The extractor needs the installed XRGB8888 FCEUX core and Pillow. It
**overwrites** `assets/area_intro/`:

```sh
python3 tools/fceux/extract_area_intro.py "Hudson's Adventure Island (USA).nes"
python3 tools/fceux/verify_area_intro.py "Hudson's Adventure Island (USA).nes"
```

The verifier compares a Python timing/render model against every frame from
the handoff through the black pause, checks the quiet middle portion of the
intro audio, and samples different Start times and buttons. It does **not**
run the actual GML. GMS 1.4.1760 runtime testing is still needed, including
checking room/instance event ordering and audio on your system.
