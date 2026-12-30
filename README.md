# TMNT II: The Arcade Game (NES) — GMS 1.4.1760 Recreation

Recreating *Teenage Mutant Ninja Turtles II: The Arcade Game* (NES) in
**GameMaker: Studio 1.4.1760**. Graphics and audio are extracted with **FCEUX**
(JSNES is avoided because it swaps red and blue). The user transfers the
extracted assets and GML code into GMS 1.4.1760 following the step-by-step
guides in `docs/`.

## Repository layout

```
Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes   (source ROM)
assets/graphics/title/       Extracted, cleaned title-screen PNGs + palette
assets/graphics/char_select/ Character-select sprites + palette
assets/graphics/stage_intro/ Scene 1 city/rooftop atlases, font atlas + palette
assets/audio/title/          Title menu SFX: snd_menu_move.wav, snd_menu_confirm.wav
assets/audio/char_select/    Character-select music and SFX
assets/audio/stage_intro/    Frame-aligned Scene 1 music/SFX mix
tools/extract/               FCEUX Lua capture scripts + Python post-processing
gms/title/                   GML event code for obj_title (GMS 1.4)
gms/char_select/             GML event code for obj_char_select (GMS 1.4)
gms/stage_intro/             Scene 1 intro GML and the original placeholder
docs/STEP_BY_STEP_GMS.md     Transfer guide for GMS 1.4.1760
docs/EXTRACTION_NOTES.md   ROM, palette, boot timeline, coordinate map
```

## Milestone status

- [x] **Title screen** — FCEUX extraction, ULTRA Games logo and © KONAMI 1990
      removed, exact-palette transparent sprites, GMS 1.4 `obj_title` code,
      step-by-step transfer guide and black-screen troubleshooting. No copyright
      screen, no attract/demo.
- [x] Character select ("SELECT YOUR TURTLE") — extracted sprites, music/SFX,
      GMS 1.4 code, and transfer guide
- [ ] Scene 1 intro — city/rooftop animation, typewriter text, per-character
      fades, final fade, blackout, and frame-aligned intro audio are implemented;
      GMS import and F5 validation are still pending
- [ ] Gameplay, enemies, HUD, audio/music

See `docs/STEP_BY_STEP_GMS.md` for the title, character-select, and Scene 1
transfer instructions.
