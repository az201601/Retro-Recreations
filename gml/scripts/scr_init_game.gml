/// scr_init_game()
// Initializes or resets a fresh 1-player game on Stage 1 (PRG $82D5-$8306).
// Currently populated through Step 4 (scroll, HUD, input, pause, audio, player).

global.gstate = global.GS_PLAY;
global.scroll_x = 0;
global.scroll_frozen = false;
global.boss_defeated = false; // Step 11 sets true once Big Core is defeated
global.frame_count = 0;       // NES $02
global.paused = false;        // NES $15

// NES joypad edge-detection bitmasks (bit 0=R,1=L,2=D,3=U,4=Start,6=B,7=A)
global.in_prev = 0;
global.in_held = 0;
global.in_press = 0;

// HUD & player progression state (hi_score persists across restarts)
global.score_val = 0;
global.lives_val = global.START_LIVES;
global.speed_lvl = 0;        // NES $40 (0 -> 1.0 px/f; uncapped, speed caps at 8.0 px/f)
global.cursor = 0;           // 0 = none; 1..6 = SPEED UP..SHIELD (?)
global.has_missile = 0;
global.weapon = global.WPN_NORMAL;
global.options = 0;
global.shield_hp = 0;

// Ensure exactly one foreground tree overlay exists at depth = -8
with (obj_fg_trees)
{
    instance_destroy();
}
instance_create(0, 0, obj_fg_trees);

// Spawn a fresh Vic Viper at ($50, $60) = (80, 96)
with (obj_player)
{
    instance_destroy();
}
global.player_inst = instance_create(global.PL_SPAWN_X, global.PL_SPAWN_Y, obj_player);

// Clear any active/paused audio and start Beginning of the History ($93)
audio_stop_all();
global.bgm_inst = noone;
global.bgm_snd = noone;
global.rumble_inst = noone;
scr_play_bgm(snd_bgm_stage_intro, true, global.LOOP_INTRO_S, global.LOOP_INTRO_E);
