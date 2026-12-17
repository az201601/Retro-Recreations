/// scr_init_game()
// Starts a fresh 1-player game on Stage 1 (matches PRG $82D5-$8306).

global.score_val = 0;
global.next_1up = global.EXTRA_LIFE_STEP;
global.lives_val = global.START_LIVES;  // 3 (displays 3,2,1,0; game over on < 0)
global.stage = 0;
global.loop_num = 0;
global.checkpoint_screen = 0;           // Saved $24: even screen in {0,2,4,6,8}
global.saved_cursor = 0;                // Saved $22: 1 if cursor was non-zero on death
global.konami_uses = 0;                 // $3B: usable while >= 0; +1 per boss, -1 per use
global.frame_count = 0;                 // $02
global.paused = false;                  // $15
global.konami_idx = 0;                  // $33
global.in_prev = 0;
global.in_held = 0;
global.in_press = 0;

// Audio handles
if (!variable_global_exists("bgm_inst")) global.bgm_inst = noone;
if (!variable_global_exists("bgm_snd")) global.bgm_snd = noone;
if (!variable_global_exists("bgm_loop_start")) global.bgm_loop_start = 0;
if (!variable_global_exists("bgm_loop_end")) global.bgm_loop_end = 0;
if (!variable_global_exists("bgm_past_intro")) global.bgm_past_intro = false;
if (!variable_global_exists("rumble_inst")) global.rumble_inst = noone;

scr_init_checkpoint();
