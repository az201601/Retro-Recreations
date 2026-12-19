/// scr_init_game()
// Starts or resets a fresh 1-player game on Stage 1 (PRG $82D5-$8306).
// Currently populated through Step 7 (delegates per-life reset to scr_init_checkpoint).

// Fresh-game counters (hi_score persists across restarts)
global.score_val = 0;
global.next_1up = global.EXTRA_LIFE_STEP; // 100,000 pts (PRG $84D3)
global.lives_val = global.START_LIVES;    // 3 (displays 3,2,1,0; Game Over on dying at 0)
global.stage = 0;                         // NES $19 (Stage 1 = 0)
global.checkpoint_screen = 0;             // NES $24: even screen in {0, 2, 4, 6, 8}
global.saved_cursor = 0;                  // NES $22: 1 if cursor was non-zero on death
global.konami_uses = 0;                   // NES $3B: usable while >= 0; -1/use, +1/boss
global.konami_idx = 0;                    // NES $33: matched prefix length (0..9)
global.frame_count = 0;                   // NES $02
global.paused = false;                    // NES $15

// Step 8 air-only projection of the ROM Stage 1 table ($A7D0).
global.spawn_cursor = 0; global.spawn_pending = 0; global.spawn_wait = 0;
global.spawn_type = global.ET_GARUN; global.spawn_red = false;
global.spawn_x = 240; global.spawn_y = 0; global.spawn_dy = 0; global.spawn_delay = 0;
global.air_spawn_count = 61;
global.air_spawn_at[0] = 32; global.air_spawn_type[0] = global.ET_FAN; global.air_spawn_y[0] = 42; global.air_spawn_red[0] = false;
global.air_spawn_n[0] = 4; global.air_spawn_delay[0] = 10; global.air_spawn_dy[0] = 0; global.air_spawn_x[0] = 240;
global.air_spawn_at[1] = 96; global.air_spawn_type[1] = global.ET_FAN; global.air_spawn_y[1] = 160; global.air_spawn_red[1] = false;
global.air_spawn_n[1] = 4; global.air_spawn_delay[1] = 10; global.air_spawn_dy[1] = 0; global.air_spawn_x[1] = 240;
global.air_spawn_at[2] = 160; global.air_spawn_type[2] = global.ET_FAN; global.air_spawn_y[2] = 42; global.air_spawn_red[2] = false;
global.air_spawn_n[2] = 4; global.air_spawn_delay[2] = 10; global.air_spawn_dy[2] = 0; global.air_spawn_x[2] = 240;
global.air_spawn_at[3] = 224; global.air_spawn_type[3] = global.ET_FAN; global.air_spawn_y[3] = 160; global.air_spawn_red[3] = false;
global.air_spawn_n[3] = 4; global.air_spawn_delay[3] = 10; global.air_spawn_dy[3] = 0; global.air_spawn_x[3] = 240;
global.air_spawn_at[4] = 288; global.air_spawn_type[4] = global.ET_FAN; global.air_spawn_y[4] = 42; global.air_spawn_red[4] = false;
global.air_spawn_n[4] = 4; global.air_spawn_delay[4] = 10; global.air_spawn_dy[4] = 0; global.air_spawn_x[4] = 240;
global.air_spawn_at[5] = 320; global.air_spawn_type[5] = global.ET_RUGAL; global.air_spawn_y[5] = 8; global.air_spawn_red[5] = false;
global.air_spawn_n[5] = 3; global.air_spawn_delay[5] = 2; global.air_spawn_dy[5] = 52; global.air_spawn_x[5] = 240;
global.air_spawn_at[6] = 352; global.air_spawn_type[6] = global.ET_RUGAL; global.air_spawn_y[6] = 8; global.air_spawn_red[6] = false;
global.air_spawn_n[6] = 3; global.air_spawn_delay[6] = 2; global.air_spawn_dy[6] = 52; global.air_spawn_x[6] = 240;
global.air_spawn_at[7] = 384; global.air_spawn_type[7] = global.ET_RUGAL; global.air_spawn_y[7] = 8; global.air_spawn_red[7] = false;
global.air_spawn_n[7] = 3; global.air_spawn_delay[7] = 2; global.air_spawn_dy[7] = 52; global.air_spawn_x[7] = 240;
global.air_spawn_at[8] = 416; global.air_spawn_type[8] = global.ET_RUGAL; global.air_spawn_y[8] = 8; global.air_spawn_red[8] = false;
global.air_spawn_n[8] = 3; global.air_spawn_delay[8] = 2; global.air_spawn_dy[8] = 52; global.air_spawn_x[8] = 240;
global.air_spawn_at[9] = 448; global.air_spawn_type[9] = global.ET_FAN; global.air_spawn_y[9] = 42; global.air_spawn_red[9] = false;
global.air_spawn_n[9] = 4; global.air_spawn_delay[9] = 10; global.air_spawn_dy[9] = 0; global.air_spawn_x[9] = 240;
global.air_spawn_at[10] = 512; global.air_spawn_type[10] = global.ET_FAN; global.air_spawn_y[10] = 160; global.air_spawn_red[10] = false;
global.air_spawn_n[10] = 4; global.air_spawn_delay[10] = 10; global.air_spawn_dy[10] = 0; global.air_spawn_x[10] = 240;
global.air_spawn_at[11] = 576; global.air_spawn_type[11] = global.ET_FAN; global.air_spawn_y[11] = 42; global.air_spawn_red[11] = false;
global.air_spawn_n[11] = 4; global.air_spawn_delay[11] = 10; global.air_spawn_dy[11] = 0; global.air_spawn_x[11] = 240;
global.air_spawn_at[12] = 608; global.air_spawn_type[12] = global.ET_RUGAL; global.air_spawn_y[12] = 8; global.air_spawn_red[12] = false;
global.air_spawn_n[12] = 3; global.air_spawn_delay[12] = 2; global.air_spawn_dy[12] = 52; global.air_spawn_x[12] = 240;
global.air_spawn_at[13] = 640; global.air_spawn_type[13] = global.ET_RUGAL; global.air_spawn_y[13] = 8; global.air_spawn_red[13] = false;
global.air_spawn_n[13] = 3; global.air_spawn_delay[13] = 2; global.air_spawn_dy[13] = 52; global.air_spawn_x[13] = 240;
global.air_spawn_at[14] = 672; global.air_spawn_type[14] = global.ET_RUGAL; global.air_spawn_y[14] = 8; global.air_spawn_red[14] = false;
global.air_spawn_n[14] = 3; global.air_spawn_delay[14] = 2; global.air_spawn_dy[14] = 52; global.air_spawn_x[14] = 240;
global.air_spawn_at[15] = 704; global.air_spawn_type[15] = global.ET_GARUN; global.air_spawn_y[15] = 8; global.air_spawn_red[15] = false;
global.air_spawn_n[15] = 2; global.air_spawn_delay[15] = 2; global.air_spawn_dy[15] = 64; global.air_spawn_x[15] = 240;
global.air_spawn_at[16] = 736; global.air_spawn_type[16] = global.ET_GARUN; global.air_spawn_y[16] = 40; global.air_spawn_red[16] = true;
global.air_spawn_n[16] = 2; global.air_spawn_delay[16] = 2; global.air_spawn_dy[16] = 64; global.air_spawn_x[16] = 240;
global.air_spawn_at[17] = 768; global.air_spawn_type[17] = global.ET_GARUN; global.air_spawn_y[17] = 8; global.air_spawn_red[17] = false;
global.air_spawn_n[17] = 2; global.air_spawn_delay[17] = 2; global.air_spawn_dy[17] = 64; global.air_spawn_x[17] = 240;
global.air_spawn_at[18] = 800; global.air_spawn_type[18] = global.ET_RUGAL; global.air_spawn_y[18] = 8; global.air_spawn_red[18] = false;
global.air_spawn_n[18] = 3; global.air_spawn_delay[18] = 2; global.air_spawn_dy[18] = 52; global.air_spawn_x[18] = 240;
global.air_spawn_at[19] = 832; global.air_spawn_type[19] = global.ET_RUGAL; global.air_spawn_y[19] = 8; global.air_spawn_red[19] = false;
global.air_spawn_n[19] = 3; global.air_spawn_delay[19] = 2; global.air_spawn_dy[19] = 52; global.air_spawn_x[19] = 240;
global.air_spawn_at[20] = 864; global.air_spawn_type[20] = global.ET_RUGAL; global.air_spawn_y[20] = 8; global.air_spawn_red[20] = false;
global.air_spawn_n[20] = 3; global.air_spawn_delay[20] = 2; global.air_spawn_dy[20] = 52; global.air_spawn_x[20] = 240;
global.air_spawn_at[21] = 960; global.air_spawn_type[21] = global.ET_JUMPER; global.air_spawn_y[21] = 183; global.air_spawn_red[21] = true;
global.air_spawn_n[21] = 1; global.air_spawn_delay[21] = 0; global.air_spawn_dy[21] = 0; global.air_spawn_x[21] = 240;
global.air_spawn_at[22] = 992; global.air_spawn_type[22] = global.ET_JUMPER; global.air_spawn_y[22] = 183; global.air_spawn_red[22] = false;
global.air_spawn_n[22] = 1; global.air_spawn_delay[22] = 0; global.air_spawn_dy[22] = 0; global.air_spawn_x[22] = 240;
global.air_spawn_at[23] = 1024; global.air_spawn_type[23] = global.ET_RUGAL; global.air_spawn_y[23] = 8; global.air_spawn_red[23] = false;
global.air_spawn_n[23] = 3; global.air_spawn_delay[23] = 2; global.air_spawn_dy[23] = 52; global.air_spawn_x[23] = 240;
global.air_spawn_at[24] = 1056; global.air_spawn_type[24] = global.ET_RUGAL; global.air_spawn_y[24] = 8; global.air_spawn_red[24] = false;
global.air_spawn_n[24] = 3; global.air_spawn_delay[24] = 2; global.air_spawn_dy[24] = 52; global.air_spawn_x[24] = 240;
global.air_spawn_at[25] = 1120; global.air_spawn_type[25] = global.ET_GARUN; global.air_spawn_y[25] = 8; global.air_spawn_red[25] = false;
global.air_spawn_n[25] = 2; global.air_spawn_delay[25] = 2; global.air_spawn_dy[25] = 64; global.air_spawn_x[25] = 240;
global.air_spawn_at[26] = 1152; global.air_spawn_type[26] = global.ET_GARUN; global.air_spawn_y[26] = 40; global.air_spawn_red[26] = true;
global.air_spawn_n[26] = 2; global.air_spawn_delay[26] = 2; global.air_spawn_dy[26] = 64; global.air_spawn_x[26] = 240;
global.air_spawn_at[27] = 1248; global.air_spawn_type[27] = global.ET_GARUN; global.air_spawn_y[27] = 40; global.air_spawn_red[27] = false;
global.air_spawn_n[27] = 2; global.air_spawn_delay[27] = 2; global.air_spawn_dy[27] = 64; global.air_spawn_x[27] = 240;
global.air_spawn_at[28] = 1280; global.air_spawn_type[28] = global.ET_JUMPER; global.air_spawn_y[28] = 183; global.air_spawn_red[28] = false;
global.air_spawn_n[28] = 1; global.air_spawn_delay[28] = 0; global.air_spawn_dy[28] = 0; global.air_spawn_x[28] = 240;
global.air_spawn_at[29] = 1312; global.air_spawn_type[29] = global.ET_JUMPER; global.air_spawn_y[29] = 183; global.air_spawn_red[29] = true;
global.air_spawn_n[29] = 1; global.air_spawn_delay[29] = 0; global.air_spawn_dy[29] = 0; global.air_spawn_x[29] = 240;
global.air_spawn_at[30] = 1376; global.air_spawn_type[30] = global.ET_GARUN; global.air_spawn_y[30] = 8; global.air_spawn_red[30] = false;
global.air_spawn_n[30] = 2; global.air_spawn_delay[30] = 2; global.air_spawn_dy[30] = 64; global.air_spawn_x[30] = 240;
global.air_spawn_at[31] = 1408; global.air_spawn_type[31] = global.ET_GARUN; global.air_spawn_y[31] = 40; global.air_spawn_red[31] = false;
global.air_spawn_n[31] = 2; global.air_spawn_delay[31] = 2; global.air_spawn_dy[31] = 64; global.air_spawn_x[31] = 240;
global.air_spawn_at[32] = 1440; global.air_spawn_type[32] = global.ET_GARUN; global.air_spawn_y[32] = 8; global.air_spawn_red[32] = false;
global.air_spawn_n[32] = 2; global.air_spawn_delay[32] = 2; global.air_spawn_dy[32] = 64; global.air_spawn_x[32] = 240;
global.air_spawn_at[33] = 1472; global.air_spawn_type[33] = global.ET_GARUN; global.air_spawn_y[33] = 40; global.air_spawn_red[33] = false;
global.air_spawn_n[33] = 2; global.air_spawn_delay[33] = 2; global.air_spawn_dy[33] = 64; global.air_spawn_x[33] = 240;
global.air_spawn_at[34] = 1504; global.air_spawn_type[34] = global.ET_GARUN; global.air_spawn_y[34] = 8; global.air_spawn_red[34] = false;
global.air_spawn_n[34] = 2; global.air_spawn_delay[34] = 2; global.air_spawn_dy[34] = 64; global.air_spawn_x[34] = 240;
global.air_spawn_at[35] = 1600; global.air_spawn_type[35] = global.ET_JUMPER; global.air_spawn_y[35] = 183; global.air_spawn_red[35] = true;
global.air_spawn_n[35] = 1; global.air_spawn_delay[35] = 0; global.air_spawn_dy[35] = 0; global.air_spawn_x[35] = 240;
global.air_spawn_at[36] = 1632; global.air_spawn_type[36] = global.ET_RUGAL; global.air_spawn_y[36] = 8; global.air_spawn_red[36] = false;
global.air_spawn_n[36] = 3; global.air_spawn_delay[36] = 2; global.air_spawn_dy[36] = 52; global.air_spawn_x[36] = 240;
global.air_spawn_at[37] = 1664; global.air_spawn_type[37] = global.ET_RUGAL; global.air_spawn_y[37] = 8; global.air_spawn_red[37] = false;
global.air_spawn_n[37] = 3; global.air_spawn_delay[37] = 2; global.air_spawn_dy[37] = 52; global.air_spawn_x[37] = 240;
global.air_spawn_at[38] = 1696; global.air_spawn_type[38] = global.ET_RUGAL; global.air_spawn_y[38] = 8; global.air_spawn_red[38] = false;
global.air_spawn_n[38] = 3; global.air_spawn_delay[38] = 2; global.air_spawn_dy[38] = 52; global.air_spawn_x[38] = 240;
global.air_spawn_at[39] = 1728; global.air_spawn_type[39] = global.ET_JUMPER; global.air_spawn_y[39] = 183; global.air_spawn_red[39] = true;
global.air_spawn_n[39] = 1; global.air_spawn_delay[39] = 0; global.air_spawn_dy[39] = 0; global.air_spawn_x[39] = 240;
global.air_spawn_at[40] = 1760; global.air_spawn_type[40] = global.ET_GARUN; global.air_spawn_y[40] = 8; global.air_spawn_red[40] = false;
global.air_spawn_n[40] = 2; global.air_spawn_delay[40] = 2; global.air_spawn_dy[40] = 64; global.air_spawn_x[40] = 240;
global.air_spawn_at[41] = 1792; global.air_spawn_type[41] = global.ET_GARUN; global.air_spawn_y[41] = 40; global.air_spawn_red[41] = false;
global.air_spawn_n[41] = 2; global.air_spawn_delay[41] = 2; global.air_spawn_dy[41] = 64; global.air_spawn_x[41] = 240;
global.air_spawn_at[42] = 1904; global.air_spawn_type[42] = global.ET_RUGAL; global.air_spawn_y[42] = 8; global.air_spawn_red[42] = false;
global.air_spawn_n[42] = 3; global.air_spawn_delay[42] = 2; global.air_spawn_dy[42] = 52; global.air_spawn_x[42] = 240;
global.air_spawn_at[43] = 1936; global.air_spawn_type[43] = global.ET_RUGAL; global.air_spawn_y[43] = 8; global.air_spawn_red[43] = false;
global.air_spawn_n[43] = 3; global.air_spawn_delay[43] = 2; global.air_spawn_dy[43] = 52; global.air_spawn_x[43] = 240;
global.air_spawn_at[44] = 1968; global.air_spawn_type[44] = global.ET_RUGAL; global.air_spawn_y[44] = 8; global.air_spawn_red[44] = false;
global.air_spawn_n[44] = 3; global.air_spawn_delay[44] = 2; global.air_spawn_dy[44] = 52; global.air_spawn_x[44] = 240;
global.air_spawn_at[45] = 1984; global.air_spawn_type[45] = global.ET_GARUN; global.air_spawn_y[45] = 8; global.air_spawn_red[45] = false;
global.air_spawn_n[45] = 2; global.air_spawn_delay[45] = 2; global.air_spawn_dy[45] = 64; global.air_spawn_x[45] = 240;
global.air_spawn_at[46] = 2016; global.air_spawn_type[46] = global.ET_GARUN; global.air_spawn_y[46] = 40; global.air_spawn_red[46] = false;
global.air_spawn_n[46] = 2; global.air_spawn_delay[46] = 2; global.air_spawn_dy[46] = 64; global.air_spawn_x[46] = 240;
global.air_spawn_at[47] = 2080; global.air_spawn_type[47] = global.ET_JUMPER; global.air_spawn_y[47] = 183; global.air_spawn_red[47] = false;
global.air_spawn_n[47] = 1; global.air_spawn_delay[47] = 0; global.air_spawn_dy[47] = 0; global.air_spawn_x[47] = 240;
global.air_spawn_at[48] = 2112; global.air_spawn_type[48] = global.ET_RUGAL; global.air_spawn_y[48] = 8; global.air_spawn_red[48] = false;
global.air_spawn_n[48] = 3; global.air_spawn_delay[48] = 2; global.air_spawn_dy[48] = 52; global.air_spawn_x[48] = 240;
global.air_spawn_at[49] = 2144; global.air_spawn_type[49] = global.ET_GARUN; global.air_spawn_y[49] = 8; global.air_spawn_red[49] = false;
global.air_spawn_n[49] = 2; global.air_spawn_delay[49] = 2; global.air_spawn_dy[49] = 64; global.air_spawn_x[49] = 240;
global.air_spawn_at[50] = 2176; global.air_spawn_type[50] = global.ET_GARUN; global.air_spawn_y[50] = 40; global.air_spawn_red[50] = true;
global.air_spawn_n[50] = 2; global.air_spawn_delay[50] = 2; global.air_spawn_dy[50] = 64; global.air_spawn_x[50] = 240;
global.air_spawn_at[51] = 2240; global.air_spawn_type[51] = global.ET_RUGAL; global.air_spawn_y[51] = 8; global.air_spawn_red[51] = false;
global.air_spawn_n[51] = 3; global.air_spawn_delay[51] = 2; global.air_spawn_dy[51] = 52; global.air_spawn_x[51] = 240;
global.air_spawn_at[52] = 2368; global.air_spawn_type[52] = global.ET_GARUN; global.air_spawn_y[52] = 8; global.air_spawn_red[52] = false;
global.air_spawn_n[52] = 2; global.air_spawn_delay[52] = 2; global.air_spawn_dy[52] = 64; global.air_spawn_x[52] = 240;
global.air_spawn_at[53] = 2400; global.air_spawn_type[53] = global.ET_GARUN; global.air_spawn_y[53] = 40; global.air_spawn_red[53] = true;
global.air_spawn_n[53] = 2; global.air_spawn_delay[53] = 2; global.air_spawn_dy[53] = 64; global.air_spawn_x[53] = 240;
global.air_spawn_at[54] = 2432; global.air_spawn_type[54] = global.ET_RUGAL; global.air_spawn_y[54] = 8; global.air_spawn_red[54] = false;
global.air_spawn_n[54] = 3; global.air_spawn_delay[54] = 2; global.air_spawn_dy[54] = 52; global.air_spawn_x[54] = 240;
global.air_spawn_at[55] = 2464; global.air_spawn_type[55] = global.ET_RUGAL; global.air_spawn_y[55] = 8; global.air_spawn_red[55] = false;
global.air_spawn_n[55] = 3; global.air_spawn_delay[55] = 2; global.air_spawn_dy[55] = 52; global.air_spawn_x[55] = 240;
global.air_spawn_at[56] = 2656; global.air_spawn_type[56] = global.ET_JUMPER; global.air_spawn_y[56] = 183; global.air_spawn_red[56] = false;
global.air_spawn_n[56] = 1; global.air_spawn_delay[56] = 0; global.air_spawn_dy[56] = 0; global.air_spawn_x[56] = 240;
global.air_spawn_at[57] = 2688; global.air_spawn_type[57] = global.ET_JUMPER; global.air_spawn_y[57] = 183; global.air_spawn_red[57] = false;
global.air_spawn_n[57] = 1; global.air_spawn_delay[57] = 0; global.air_spawn_dy[57] = 0; global.air_spawn_x[57] = 240;
global.air_spawn_at[58] = 2752; global.air_spawn_type[58] = global.ET_JUMPER; global.air_spawn_y[58] = 183; global.air_spawn_red[58] = false;
global.air_spawn_n[58] = 1; global.air_spawn_delay[58] = 0; global.air_spawn_dy[58] = 0; global.air_spawn_x[58] = 240;
global.air_spawn_at[59] = 2784; global.air_spawn_type[59] = global.ET_JUMPER; global.air_spawn_y[59] = 183; global.air_spawn_red[59] = true;
global.air_spawn_n[59] = 1; global.air_spawn_delay[59] = 0; global.air_spawn_dy[59] = 0; global.air_spawn_x[59] = 240;
global.air_spawn_at[60] = 2816; global.air_spawn_type[60] = global.ET_JUMPER; global.air_spawn_y[60] = 183; global.air_spawn_red[60] = false;
global.air_spawn_n[60] = 1; global.air_spawn_delay[60] = 0; global.air_spawn_dy[60] = 0; global.air_spawn_x[60] = 240;
global.bonus_5000_spawned = false; global.bonus_1up_spawned = false;
global.bonus_5000_inst = noone; global.bonus_1up_inst = noone;

// NES joypad edge-detection bitmasks (bit 0=R,1=L,2=D,3=U,4=Start,6=B,7=A)
global.in_prev = 0;
global.in_held = 0;
global.in_press = 0;

// Clear any active or paused audio before initializing screen 0
audio_stop_all();
global.bgm_inst = noone;
global.bgm_snd = noone;
global.bgm_gain = 1;
global.rumble_inst = noone;

scr_init_checkpoint();
