# Step 1 — Title Screen + Attract/Demo cycle (GMS 1.4.1760)

Goal of this step only: **the game starts on the title screen** (movable cursor) → black pause → demo/attract stages cycling → back to title.
No gameplay, combat, HUD or character select yet — those are later steps.

> Design decision: the original NES copyright screen is **not** recreated in this project. The game boots straight to the title. (The extracted copyright capture is kept only as a reference image in `extraction/reference/scr_copyright_reference.png` — it is not imported into GameMaker.)

Assets used (already extracted in this repo):

| Asset | File | Size |
|---|---|---|
| Title screen (no cursor) | `backgrounds/scr_title.png` | 256×240 |
| Menu cursor (turtle head) | `sprites/spr_menu_cursor.png` | 18×18, transparent |
| Hallway plate | `backgrounds/bg_hallway.png` | 256×140 (draw at y=64) |
| Street plate | `backgrounds/bg_street.png` | 256×176 (draw at y=64) |
| Waterfront plate | `backgrounds/bg_waterfront.png` | 768×176 (draw at y=64; left 256 shown in Step 1) |
| Parking plate | `backgrounds/bg_parking.png` | 256×176 (draw at y=64) |
| Corridor plate | `backgrounds/bg_corridor.png` | 256×176 (draw at y=64) |
| Boss-room plate | `backgrounds/bg_bossroom.png` | 256×176 (draw at y=64) |
| Turtle walk strips | `sprites/spr_<name>_walk.png` | 256×56 = 4 frames × 64px |
| Boss idle | `sprites/spr_boss_idle.png` | 64×80 |

Measured original timings (from the attract recording, 60 fps) — copyright/boot screens intentionally skipped, game starts on title:

- Title attract timeout: 258 frames ≈ **4.3 s** (then auto-demo if no input)
- Black between title and demo: ≈ **0.85 s**
- Demo stages: hallway 50 s · street 32 s · waterfront 56 s · parking 48 s · corridor 24 s · boss room 22 s
  - Rooftop segment (12 s) is **skipped in Step 1** — its background plate was contaminated by the camera pan and still needs rebuilding in a later step. This is the only known omission.

---

## A. Project settings (do once)

1. File → New. Save as e.g. `TMNT2_Recreation.gmx`.
2. **Global Game Settings → Graphics**: uncheck **“Interpolate colours between pixels”**. This is the #1 cause of blurry NES pixels.
3. **Global Game Settings → Graphics → Scaling**: keep aspect ratio on, scale to fit window. (Window size itself is cosmetic in Step 1.)
4. Every room in this step: **256×240**, **Speed = 60** (Room properties). GameMaker 1.4 defaults to 30 fps — if you leave it, every timer/animation in this guide runs at half speed. This matters.

## B. Import backgrounds & sprites

Resources tree → right-click **Backgrounds → Add Background**, pick file, untick *Use as tileset*.
For `scr_title`: leave transparent **off**.
For stage `bg_` plates: leave transparent **off** (the black top/bottom bars are part of the NES picture; we draw plates at y=64 over a black room).
Do **not** import `extraction/reference/scr_copyright_reference.png` — reference only.

Right-click **Sprites → Add Sprite** for `spr_menu_cursor` and the `spr_*_walk` strips + `spr_boss_idle`:
- Leave transparent **on** (strips are RGBA).
- Untick *Smooth edges* if shown.
- Origin: centre / middle-bottom is fine for character sprites. For `spr_menu_cursor` set origin to **top-left (0,0)** so the measured (71,172) draw position in the GML lands exactly.

## C. Rooms (create in this order)

| Room | Background | Background colour |
|---|---|---|
| `room_title` | `scr_title` at (0,0), not tiled | black `16,16,16` |
| `room_black` | none | `16,16,16` |
| `room_demo_hallway` | `bg_hallway` at (0,64) | black |
| `room_demo_street` | `bg_street` at (0,64) | black |
| `room_demo_waterfront` | `bg_waterfront` at (0,64), tile-horizontally **off** | black |
| `room_demo_parking` | `bg_parking` at (0,64) | black |
| `room_demo_corridor` | `bg_corridor` at (0,64) | black |
| `room_demo_bossroom` | `bg_bossroom` at (0,64) | black |

Each room: width/height 256×240, speed 60. Set the first room in the resource order to `room_title` (drag it to the top / set as first room) — **this is the boot room; the game starts here.**

## D. Objects

Create two objects (GML in `step01_gml.gml`, copy event-by-event):

1. **`obj_director`** — tick **Persistent**. Place **only** in `room_title`.
   - Create / Step / Draw events from the GML file.
   - It is the whole Step-1 state machine: title → black → demo cycle → title…
   - On the title screen, Up/Down move the cursor, Enter/Z confirms. **Step-1 shortcut:** confirming goes straight to the demo. In Step 2 this branch will go to the turtle-select screen instead — one-line change, marked in the code.

2. **`obj_attract_actor`** — not persistent. Do **not** place it manually; the director creates it when a demo room starts.
   - Placeholder attract behaviour only: walk strip animating, pacing left↔right, flipping at the edges.
   - This is deliberately dumb. Real enemy/player AI, jumping, attacks and floors come in later steps — the actor here just proves the demo rooms are alive and gives you something to replace.

## E. Test checklist for Step 1

- [ ] Run (F5): **title screen appears immediately** (no copyright screen), sharp (no blur), banner intact, no baked-in cursor.
- [ ] Up/Down moves the turtle-head cursor between “1 TURTLE” / “2 TURTLES”; Enter/Z (or timeout ~4.3 s) → black for ~0.9 s.
- [ ] Demo: hallway (Leo walking) → street (Mike) → waterfront (Don) → parking (Mike) → corridor (Raph) → boss room (Don + boss standing right) → back to title.
- [ ] Stage plates sit at y=64 with black above — empty until the HUD step, that is expected.

## Notes / known Step-1 simplifications

- Waterfront plate is 768 px wide; Step 1 shows the left 256 px. Horizontal camera work is a later step.
- Hallway fire strip (`sprites/spr_fire.png`, two 256×36 phases at y=204) is not drawn yet — add with the HUD/floor step so timing stays one-step-at-a-time.
- Attract actor pacing speed/ground line (y≈200) is a placeholder per stage; real floor heights get measured in the gameplay step.
- Demo uses the measured real durations above. For quick testing, temporarily set the timers to 6 seconds (marked in code), then restore.
