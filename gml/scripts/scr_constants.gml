/// scr_constants()
// Initializes global ROM-verified constants for NES Gradius (USA) Stage 1.
// Uses global.* fields instead of #macro / enum for strict GMS 1.4.1760 compatibility.
// Currently populated through Step 7 (viewport, scroll, HUD, pause, audio, player,
// collision, weapons, power-ups, shield, and Konami code).

// Viewport & layout (native 256x240 NTSC PPU, sprite-0 HUD split at y = 209)
global.SCREEN_W = 256;
global.SCREEN_H = 240;
global.PLAY_H = 209;
global.HUD_Y = 209;

// Game states (matches NES $1B progression)
global.GS_PLAY = 0;          // Normal scrolling & play ($1B = $80)
global.GS_DYING = 5;         // 120-frame death explosion ($1B = $A0, $C1E0)
global.GS_GAMEOVER = 6;      // 1P GAME OVER banner ($1B = $C0, $980E)

// Scroll speed & Stage 1 milestones (PRG $834F, $837A-$839A, $98EE, $98FD, $991A, $9A3D)
global.SCROLL_SPEED = 0.5;          // +$80/256 px/frame
global.SC_STAGE1_FADE = 768;        // $0300: fade out $93 as terrain enters right edge
global.SC_STAGE1_BGM = 1024;        // $0400: Challenger 1985 ($96)
global.SC_VOLCANO_FADE = 2816;      // $0B00: fade out $96 before twin volcanoes
global.SC_VOLCANO_STOP = 3072;      // $0C00: Aircraft Carrier ($A5) + rumble ($0F)
global.SC_BOSS_STOP = 3328;         // $0D00: Big Core boss arena
global.SC_POST_BOSS_BGM = 3359;     // $0D1F: restart Beginning of the History ($93)
global.SC_STAGE_END = 3584;         // $0E00: end of Stage 1
global.CP_MAX_SCREEN = 8;           // $97BB: even checkpoint screens {0,2,4,6,8}

// Player (Vic Viper) constants (PRG $9BD4, $9FFC-$A0C7)
global.PL_MIN_X = 16;               // $10
global.PL_MAX_X = 240;              // $F0
global.PL_MIN_Y = 16;               // $10
global.PL_MAX_Y = 192;              // $C0
global.PL_SPAWN_X = 80;             // $50
global.PL_SPAWN_Y = 96;             // $60
global.PL_MAX_SPEED_NUM = 16;       // $A00B: min(speed_lvl + 2, 16) * 0.5 -> max 8.0 px/f
global.PL_TILT_FRAMES = 8;          // $A0BA: frames before banking up/down
global.DEATH_DELAY = 120;           // $C1E0 ($78): frames before respawn / Game Over
global.GAMEOVER_DELAY = 120;        // $9823 ($78): Game Over timer

// HUD, score, lives & power-up slot constants (PRG $8052, $82FA, $8300, $8498, $899B, $89D5)
global.START_LIVES = 3;         // Displays 3,2,1,0; game over when dying at 0
global.EXTRA_LIFE_STEP = 100000;// $84D3 / $8300: 1UP every 100,000 pts
global.MAX_SCORE = 9999990;     // 7 digits with trailing zero
global.OPT_MAX = 2;             // Max Options on NES Gradius
global.OPT_TRAIL_LEN = 24;      // $A08C ($18): circular movement history slots
global.OPT_TRAIL_GAP = 11;      // $A2AA ($0B): movement frames behind previous emitter
global.SHIELD_MAX_HP = 5;       // $899B: ? Shield absorbs 5 hits (blue 2..5, red 1)
global.AUTOFIRE_NORMAL = 20;    // $9B5E ($14): frames between held-A shots
global.AUTOFIRE_RAPID = 4;      // $8958: secret red-capsule wrap rapid-fire delay
global.PSHOT_MAX = 9;           // 3 emitters x (slot A, slot B, missile)

// Primary weapon modes ($44)
global.WPN_NORMAL = 0;
global.WPN_LASER = 1;
global.WPN_DOUBLE = 2;

// Player shot types ($0163): 0=normal, 1=laser, 2=double-up, 3=missile
global.SHOT_NORMAL = 0;
global.SHOT_LASER = 1;
global.SHOT_DOUBLE = 2;
global.SHOT_MISSILE = 3;

// Step 8: basic air-enemy types, ROM sprite geometry, and 10-slot pool.
global.ET_GARUN = 4;
global.ET_FAN = 5;
global.ET_JUMPER = 6;
global.ET_RUGAL = 8;
global.ET_SECRET_1UP = 39;
global.ET_SECRET_5000 = 41;
global.ENEMY_POOL = 10;
global.ENEMY_SIZE = 16;
global.EXPLOSION_STEP = 6;
global.ENEMY_SPAWN_START = 32;
global.ENEMY_SPAWN_END = 2816;
global.enemy_slot[0] = noone; global.enemy_slot[1] = noone;
global.enemy_slot[2] = noone; global.enemy_slot[3] = noone;
global.enemy_slot[4] = noone; global.enemy_slot[5] = noone;
global.enemy_slot[6] = noone; global.enemy_slot[7] = noone;
global.enemy_slot[8] = noone; global.enemy_slot[9] = noone;

// Konami code sequence while paused: U U D D L R L R B A (PRG $9793)
global.KONAMI[0] = 8;  global.KONAMI[1] = 8;  global.KONAMI[2] = 4;  global.KONAMI[3] = 4;
global.KONAMI[4] = 2;  global.KONAMI[5] = 1;  global.KONAMI[6] = 2;  global.KONAMI[7] = 1;
global.KONAMI[8] = 64; global.KONAMI[9] = 128;

// Audio loop metadata (seconds, anchored to first $ED02 sounding frame at 44.1 kHz).
// Intro+loop BGMs ($93, $96, $A5) include 60 NES frames (~1.0 s) of authentic loop-2
// audio past loop_end so scr_fx_step() seeks without clipping or drift.
global.LOOP_INTRO_S = 12.778957;  global.LOOP_INTRO_E = 29.817574; // $93: 768f..1792f (1024f loop)
global.LOOP_S1_S    = 7.188163;   global.LOOP_S1_E    = 27.953968; // $96: 432f..1680f (1248f loop)
global.LOOP_BOSS_S  = 1.297868;   global.LOOP_BOSS_E  = 7.687347;  // $A5: 78f..462f (384f loop)
global.LOOP_VOLC_S  = 0.000000;   global.LOOP_VOLC_E  = 2.495896;  // $0F: 0f..150f (native loop)

// Runtime handles initialized once here (avoids post-1.4.1760 variable_global_exists)
global.bgm_inst = noone;
global.bgm_snd = noone;
global.bgm_loop_start = 0;
global.bgm_loop_end = 0;
global.bgm_past_intro = false;
global.bgm_last_seek_frame = -999;
global.bgm_gain = 1;
global.rumble_inst = noone;
global.player_inst = noone;

// Persistent hi-score & window scale (scr_constants runs once in obj_game Create)
global.hi_score = 50000;
global.win_scale = 3;        // 3x -> 768x720; F1 cycles 1x..4x
