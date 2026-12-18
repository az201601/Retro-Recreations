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
