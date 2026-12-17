/// scr_constants()
// Initializes global ROM-verified constants for NES Gradius (USA) Core + Stage 1.
// Uses global.* fields instead of #macro / enum for strict GMS 1.4.1760 compatibility.

// Viewport & layout (native 256x240 NTSC PPU, vertical scroll $13 = 12, sprite-0 split at y = 209)
global.SCREEN_W = 256;
global.SCREEN_H = 240;
global.PLAY_H = 209;
global.HUD_Y = 209;

// Game states (matches NES $1B progression for Stage 1)
global.GS_PLAY = 0;          // Normal scrolling & spawning ($1B = $80)
global.GS_VOLCANO_WAIT = 1;  // Twin volcano eruption pause ($1B = $82)
global.GS_POST_VOLCANO = 2;  // Scroll $0C00 -> $0D00 ($1B = $84)
global.GS_BOSS = 3;          // Big Core battle at $0D00 ($1B = $85)
global.GS_POST_BOSS = 4;     // Scroll $0D00 -> $0E00 ($1B = $86)
global.GS_DYING = 5;         // 120-frame death explosion ($1B = $A0, $C1E0)
global.GS_GAMEOVER = 6;      // 1P GAME OVER banner ($1B = $C0, $980E)
global.GS_STAGE_CLEAR = 7;   // Stage 1 cleared ($0E00 reached)

// Scroll milestones (PRG $834F, $9A3D, $98FD)
global.SCROLL_SPEED = 0.5;          // $98EE: +$80/256 px per frame
global.SC_STAGE1_BGM = 1024;        // $0400: start Beginning of the History
global.SC_VOLCANO_STOP = 3072;      // $0C00: stop for twin volcanoes, start Aircraft Carrier
global.SC_BOSS_STOP = 3328;         // $0D00: stop for Big Core
global.SC_POST_BOSS_BGM = 3359;     // $0D1F: restart Challenger 1985 after boss
global.SC_STAGE_END = 3584;         // $0E00: end of Stage 1

// Player constants (PRG $9FFC-$A2BF, $82FA, $8300, $9B5E, $9BD4)
global.PL_MIN_X = 16;               // $10
global.PL_MAX_X = 240;              // $F0
global.PL_MIN_Y = 16;               // $10
global.PL_MAX_Y = 192;              // $C0
global.PL_SPAWN_X = 80;             // $50 ($9BD4 = $65)
global.PL_SPAWN_Y = 96;             // $60 ($9BD4 = $65)
global.PL_MAX_SPEED_NUM = 16;       // $A00B: min(speed_lvl + 2, 16) / 2 -> max 8.0 px/f
global.PL_TILT_FRAMES = 8;          // $A0BA
global.OPT_TRAIL_LEN = 24;          // $A08C ($18)
global.OPT_TRAIL_GAP = 11;          // $A2AA ($0B movement frames behind previous)
global.OPT_MAX = 2;                 // $89D5
global.SHIELD_MAX_HP = 5;           // $899B
global.AUTOFIRE_NORMAL = 20;        // $9B5E ($14)
global.AUTOFIRE_RAPID = 4;          // $8958 (secret red-capsule wrap when thousands digit == 0)
global.DEATH_DELAY = 120;           // $C1E0 ($78)
global.GAMEOVER_DELAY = 120;        // $9823 ($78)
global.START_LIVES = 3;             // $82FA (displays 3,2,1,0; game over when < 0)
global.EXTRA_LIFE_STEP = 100000;    // $84D3 / $8300 ($01 in 100,000s BCD byte)
global.MAX_SCORE = 9999990;         // $8498

// Primary weapon modes ($44)
global.WPN_NORMAL = 0;
global.WPN_LASER = 1;
global.WPN_DOUBLE = 2;

// Player shot types ($0163): 0=normal, 1=laser, 2=double-up, 3=missile
global.SHOT_NORMAL = 0;
global.SHOT_LASER = 1;
global.SHOT_DOUBLE = 2;
global.SHOT_MISSILE = 3;

// Hitbox tables (PRG $BFCE-$BFE1)
global.SHOT_XOFF[0] = 8;  global.SHOT_XOFF[1] = 16; global.SHOT_XOFF[2] = 8;  global.SHOT_XOFF[3] = 8;
global.SHOT_XWID[0] = 16; global.SHOT_XWID[1] = 48; global.SHOT_XWID[2] = 16; global.SHOT_XWID[3] = 16;
global.SHOT_YOFF[0] = 8;  global.SHOT_YOFF[1] = 8;  global.SHOT_YOFF[2] = 8;  global.SHOT_YOFF[3] = 0;

global.EN_SIZEX[0] = 16; global.EN_SIZEX[1] = 32; global.EN_SIZEX[2] = 48; global.EN_SIZEX[3] = 16;
global.EN_SIZEY[0] = 16; global.EN_SIZEY[1] = 32; global.EN_SIZEY[2] = 48; global.EN_SIZEY[3] = 2;

// Enemy bullet hitbox tables (PRG $C202-$C226)
global.EBUL_PXOFF[0] = 0;  global.EBUL_PXOFF[1] = 6;  global.EBUL_PXOFF[2] = 6;
global.EBUL_PYOFF[0] = 0;  global.EBUL_PYOFF[1] = 8;  global.EBUL_PYOFF[2] = 12;
global.EBUL_W[0] = 16;     global.EBUL_W[1] = 22;     global.EBUL_W[2] = 22;
global.EBUL_H[0] = 8;      global.EBUL_H[1] = 18;     global.EBUL_H[2] = 18;

// Bullet spawn offsets by muzzle dir 0..8 (PRG $BC32/$BC3B)
global.MUZ_DX[0] = 0;  global.MUZ_DY[0] = 0;
global.MUZ_DX[1] = -8; global.MUZ_DY[1] = -8;
global.MUZ_DX[2] = 8;  global.MUZ_DY[2] = -8;
global.MUZ_DX[3] = -8; global.MUZ_DY[3] = 8;
global.MUZ_DX[4] = 8;  global.MUZ_DY[4] = 8;
global.MUZ_DX[5] = 0;  global.MUZ_DY[5] = -8;
global.MUZ_DX[6] = -8; global.MUZ_DY[6] = 0;
global.MUZ_DX[7] = 8;  global.MUZ_DY[7] = 0;
global.MUZ_DX[8] = 0;  global.MUZ_DY[8] = 8;

// Stage 1 enemy type IDs ($030C & $7F)
global.ET_GARUN = 4;          // $04 parabolic wave
global.ET_FAN = 5;            // $05 4-ship turning formation
global.ET_JUMPER = 6;         // $06 hopping enemy
global.ET_DUCKER_FLOOR = 7;   // $07 floor walker (enters from left)
global.ET_RUGAL = 8;          // $08 vertical-tracking ship
global.ET_RUSH_FLOOR = 9;     // $09 hatch-spawned (rises then cruises left)
global.ET_VOLCANO_ROCK = 10;  // $0A erupting rock
global.ET_RUSH_CEIL = 12;     // $0C hatch-spawned (descends then cruises left)
global.ET_HATCH_FLOOR = 15;   // $0F floor hatch (5 HP)
global.ET_HATCH_CEIL = 16;    // $10 ceiling hatch (5 HP)
global.ET_TURRET_FLOOR = 17;  // $11 Dee-01 floor turret
global.ET_TURRET_CEIL = 18;   // $12 Dee-01 ceiling turret
global.ET_DUCKER_CEIL = 19;   // $13 ceiling walker (enters from left)
global.ET_SECRET_1UP = 39;    // $27 invisible hidden 1UP (if thousands digit even)
global.ET_SECRET_5000 = 41;   // $29 invisible hidden 5000 pts

// Volcano eruption duration = VOLC_HI[rank] * 256 frames (PRG $9A35)
global.VOLC_HI[0] = 3; global.VOLC_HI[1] = 3; global.VOLC_HI[2] = 4; global.VOLC_HI[3] = 4;
global.VOLC_HI[4] = 5; global.VOLC_HI[5] = 5; global.VOLC_HI[6] = 6; global.VOLC_HI[7] = 6;

// Hatch-spawned Rush fire interval by rank (PRG $B01D)
global.RUSH_FIRE[0] = 100; global.RUSH_FIRE[1] = 70; global.RUSH_FIRE[2] = 60; global.RUSH_FIRE[3] = 55;
global.RUSH_FIRE[4] = 50;  global.RUSH_FIRE[5] = 45; global.RUSH_FIRE[6] = 40; global.RUSH_FIRE[7] = 35;
global.RUSH_FIRE[8] = 30;

// Ducker fire interval by rank (PRG $B6D2)
global.DUCK_FIRE[0] = 60; global.DUCK_FIRE[1] = 55; global.DUCK_FIRE[2] = 50; global.DUCK_FIRE[3] = 45;
global.DUCK_FIRE[4] = 40; global.DUCK_FIRE[5] = 40; global.DUCK_FIRE[6] = 35; global.DUCK_FIRE[7] = 35;

// Big Core rank tables (PRG $B8F8, $B901, $B90A, $BAFF, $BB07)
global.BC_VY[0] = 1.0;    global.BC_VY[1] = 1.125; global.BC_VY[2] = 1.25;  global.BC_VY[3] = 1.375;
global.BC_VY[4] = 1.5;    global.BC_VY[5] = 1.625; global.BC_VY[6] = 1.75;  global.BC_VY[7] = 1.9375;
global.BC_VY[8] = 2.0;

global.BC_FIRE[0] = 90; global.BC_FIRE[1] = 80; global.BC_FIRE[2] = 70; global.BC_FIRE[3] = 60;
global.BC_FIRE[4] = 50; global.BC_FIRE[5] = 40; global.BC_FIRE[6] = 35; global.BC_FIRE[7] = 35;
global.BC_FIRE[8] = 35;

global.BC_LSPD[0] = 2.75; global.BC_LSPD[1] = 3.0;  global.BC_LSPD[2] = 3.25; global.BC_LSPD[3] = 3.5;
global.BC_LSPD[4] = 3.75; global.BC_LSPD[5] = 4.0;  global.BC_LSPD[6] = 4.25; global.BC_LSPD[7] = 4.5;
global.BC_LSPD[8] = 4.5;

// Big Core 4-laser spawn offsets (PRG $BAF7 / $BAFB)
global.BC_LX[0] = 8;   global.BC_LY[0] = -15;
global.BC_LX[1] = -8;  global.BC_LY[1] = -2;
global.BC_LX[2] = -8;  global.BC_LY[2] = 10;
global.BC_LX[3] = 8;   global.BC_LY[3] = 23;

// Jumper bounce horizontal flip flags (PRG $B200: 1 reverses X on 3rd hop)
global.JUMPER_FLIP[0] = 0; global.JUMPER_FLIP[1] = 0; global.JUMPER_FLIP[2] = 1;
global.JUMPER_FLIP[3] = 0; global.JUMPER_FLIP[4] = 0;

// Konami code sequence: U U D D L R L R B A (PRG $9793)
global.KONAMI[0] = 8;  global.KONAMI[1] = 8;  global.KONAMI[2] = 4;  global.KONAMI[3] = 4;
global.KONAMI[4] = 2;  global.KONAMI[5] = 1;  global.KONAMI[6] = 2;  global.KONAMI[7] = 1;
global.KONAMI[8] = 64; global.KONAMI[9] = 128;

// Audio loop metadata (seconds, extracted from 44.1 kHz WAVs via Konami driver state trace)
global.LOOP_INTRO_S = 12.795601;  global.LOOP_INTRO_E = 29.834195;
global.LOOP_S1_S    = 7.204807;   global.LOOP_S1_E    = 27.970612;
global.LOOP_BOSS_S  = 1.314512;   global.LOOP_BOSS_E  = 7.703605;
global.LOOP_VOLC_S  = 0.016644;   global.LOOP_VOLC_E  = 2.512540;

// Load ROM-extracted Stage 1 collision bitmap and spawn/volcano tables
scr_stage1_collision_data();
scr_stage1_spawns();

// Persistent hi-score initialized to 0050000 once (PRG $8052)
if (!variable_global_exists("hi_score"))
{
    global.hi_score = 50000;
}
global.win_scale = 3;
