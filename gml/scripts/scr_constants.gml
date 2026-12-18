/// scr_constants()
// Initializes global ROM-verified constants for NES Gradius (USA) Stage 1.
// Uses global.* fields instead of #macro / enum for strict GMS 1.4.1760 compatibility.
// Currently populated for Step 1 (window, viewport, and Stage 1 scrolling map).

// Viewport & layout (native 256x240 NTSC PPU, sprite-0 HUD split at y = 209)
global.SCREEN_W = 256;
global.SCREEN_H = 240;
global.PLAY_H = 209;
global.HUD_Y = 209;

// Scroll speed & Stage 1 end (PRG $98EE: +$80/256 px/frame; PRG $98FD: $0E00 = 3584)
global.SCROLL_SPEED = 0.5;
global.SC_STAGE_END = 3584;

// Default window scale (3x -> 768x720; F1 cycles 1x..4x)
global.win_scale = 3;
