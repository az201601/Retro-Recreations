/// scr_constants()
// Initializes global ROM-verified constants for NES Gradius (USA) Stage 1.
// Uses global.* fields instead of #macro / enum for strict GMS 1.4.1760 compatibility.
// Currently populated through Step 2 (viewport, scroll, HUD, and pause).

// Viewport & layout (native 256x240 NTSC PPU, sprite-0 HUD split at y = 209)
global.SCREEN_W = 256;
global.SCREEN_H = 240;
global.PLAY_H = 209;
global.HUD_Y = 209;

// Game states (matches NES $1B progression)
global.GS_PLAY = 0;          // Normal scrolling & play ($1B = $80)
global.GS_GAMEOVER = 6;      // 1P GAME OVER banner ($1B = $C0, $980E)

// Scroll speed & Stage 1 end (PRG $98EE: +$80/256 px/frame; PRG $98FD: $0E00 = 3584)
global.SCROLL_SPEED = 0.5;
global.SC_STAGE_END = 3584;

// HUD, score, lives & power-up slot constants (PRG $8052, $82FA, $8498, $89D5)
global.START_LIVES = 3;      // Displays 3,2,1,0; game over when dying at 0
global.MAX_SCORE = 9999990;  // 7 digits with trailing zero
global.OPT_MAX = 2;          // Max Options on NES Gradius
global.WPN_NORMAL = 0;
global.WPN_LASER = 1;
global.WPN_DOUBLE = 2;

// Persistent hi-score & window scale (scr_constants runs once in obj_game Create)
global.hi_score = 50000;
global.win_scale = 3;        // 3x -> 768x720; F1 cycles 1x..4x
