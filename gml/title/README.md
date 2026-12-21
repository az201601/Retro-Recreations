# Adventure Island title screen — GameMaker: Studio 1.4

This is a transfer kit, **not a GameMaker project**. The graphics and sound
were captured from the supplied USA ROM with the headless FCEUX Libretro core.
The supplied `title_reference.png` is a visual reference; do not import it as
one of the sprites below.

## Import into your project

1. Create a room, for example `rm_title`, with width **256**, height **240**,
   room speed **60**, views disabled, and no backgrounds. Make it the first
   room while testing. Disable texture interpolation and use integer scaling
   to keep the NES pixels sharp. Set the game/application surface to 256×240
   if your project changes it elsewhere.
2. Create these sprite resources, all with origin **(0, 0)** and transparency
   retained. Import the two strips as **four horizontal 32×32 subimages**
   each, with zero spacing and zero offsets; do not import each strip as one
   single image. Each of the other sprite resources has one subimage.

   | GameMaker resource | File in `assets/title/` |
   |---|---|
   | `spr_title_art` | `spr_title_art.png` (256×240) |
   | `spr_title_art_transition` | `spr_title_art_transition.png` (256×240) |
   | `spr_title_score` | `spr_title_score.png` (16×8) |
   | `spr_title_walk_left` | `spr_title_walk_left_strip.png` (128×32 strip) |
   | `spr_title_walk_right` | `spr_title_walk_right_strip.png` (128×32 strip) |

3. Create a sound named `snd_title` from `assets/title/snd_title.wav`. Use
   the new audio engine. It is a 44.1 kHz mono capture, played **once**, not
   looped: the original tune ends while the title continues to wait.
4. Create an object named `obj_title`, with **no assigned sprite**, and place
   one instance at (0, 0) in `rm_title`. Copy the contents of these files into
   the corresponding object events:

   | Event | File |
   |---|---|
   | Create | `obj_title_create.gml` |
   | Step → Step | `obj_title_step.gml` |
   | Draw → Draw | `obj_title_draw.gml` |
   | Destroy | `obj_title_destroy.gml` |
   | Other → User Defined 0 | `obj_title_user0.gml` |
   | Other → User Defined 1 | `obj_title_user1.gml` |

   If you use the project's existing global audio/surface/controller system,
   integrate these events with it rather than starting a second music player.

## Controls and current boundary

- **Enter** or gamepad **Start** starts the game once the title has arrived.
- **Shift** or gamepad **Select** resets the attract timer. During the
  incoming scroll, either Start or Select skips to the end of the scroll;
  release and press Start again to start the game.
- After **2,048 idle frames** following arrival or Select, the original
  transitions to its attract sequence. Start and attract both display the
  measured two-frame transition before the handoff.
- The AREA/ROUND introduction, gameplay, and demo playback are **not built
  yet**. For now both User Defined events are empty and the screen stays black.
  Connect event 0 to the real new-game flow and event 1 to the demo once those
  are implemented. No nonexistent rooms are referenced by the code.
- The two displayed score values are the captured zero-score graphics, not
  a dynamic score/high-score system yet. Gamepad support uses device slot 0.

## Capture and verification notes

The emulator's video was captured at 256×240 using its XRGB8888 default
palette; the blue backdrop is RGB **36, 24, 142**. The normal power-on
capture reaches its resting title at frame 265 and shows the top score from
frame 266. Artwork scrolls one pixel per frame, and the character advances
every five frames. The `Power on` text visible in some emulator screenshots
is an FCEUX overlay and is not part of the assets.

The core reports approximately **60.0998 frames/second**; a 60 FPS GameMaker
room is slightly slower, and its audio device and startup scheduling may
introduce small synchronization differences. These are emulator observations,
not a hardware accuracy certification.

`tools/fceux/extract_title.py` regenerates the PNGs and sound. It needs Pillow
and the built core; it captures the first 25 seconds, preserving the whole
one-shot title music. The source capture is dual-mono and the script verifies
that before saving mono. The script deliberately replaces prior files in
`assets/title/`.

`tools/fceux/verify_title.py` compares a Python model of the supplied timing
and reconstructed images with selected FCEUX frames for the normal intro,
early skip, Start, and Select. It masks the emulator's temporary OSD. This is
not a GameMaker runtime test: **the GML still needs testing in your installed
GMS 1.4.1760**. On this machine the 59 sampled frames matched.

The ROM used for these captures has SHA-256
`b5cb5eb40e5926403be364bd151ef98fa433a5aa82b24470e483f2fd90f48956`.
