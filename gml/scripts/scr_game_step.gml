/// scr_game_step()
// Master 60 Hz frame update driven by obj_game (Step 4: input, pause, scroll, audio, player).

var cur, spd, sc_prev, sc_now;

// 0. Cycle crisp integer window scale (1x / 2x / 3x / 4x)
if (keyboard_check_pressed(vk_f1))
{
    global.win_scale += 1;
    if (global.win_scale > 4) global.win_scale = 1;
    window_set_size(global.SCREEN_W * global.win_scale, global.SCREEN_H * global.win_scale);
}

// 1. Read keyboard into NES joypad bitmask ($08 / $0C):
//    bit 0=R, 1=L, 2=D, 3=U, 4=Start, 6=B (Power-Up), 7=A (Fire)
cur = 0;
if (keyboard_check(vk_right) || keyboard_check(ord("D"))) cur |= 1;
if (keyboard_check(vk_left)  || keyboard_check(ord("A"))) cur |= 2;
if (keyboard_check(vk_down)  || keyboard_check(ord("S"))) cur |= 4;
if (keyboard_check(vk_up)    || keyboard_check(ord("W"))) cur |= 8;
if (keyboard_check(vk_enter))                             cur |= 16;
if (keyboard_check(ord("X")) || keyboard_check(ord("K"))) cur |= 64;
if (keyboard_check(ord("Z")) || keyboard_check(ord("J")) || keyboard_check(vk_space)) cur |= 128;

global.in_prev = global.in_held;
global.in_held = cur;
global.in_press = cur & (255 - global.in_prev);

// 2. Restart from the beginning
if (keyboard_check_pressed(ord("R")))
{
    scr_init_game();
    exit;
}

// 3. Pause toggle on Start / Enter (freezes scroll/ship, pauses BGM/rumble, plays $3B chime)
if ((global.in_press & 16) != 0)
{
    global.paused = !global.paused;
    if (global.paused)
    {
        audio_pause_all();
        audio_play_sound(snd_sfx_pause, 10, false);
    }
    else
    {
        audio_resume_all();
    }
    exit;
}

if (global.paused)
{
    exit;
}

global.frame_count += 1;

// Temporary Step 4 test helper (removed in Step 5):
//   top-row 4 = cycle speed_lvl 0..14 (1.0..8.0 px/f in 0.5 px/f steps)
if (keyboard_check_pressed(ord("4")))
{
    global.speed_lvl = (global.speed_lvl + 1) mod 15;
}

// 4. Advance Stage 1 playfield scroll & trigger ROM music milestones
sc_prev = floor(global.scroll_x);
if (!global.scroll_frozen)
{
    spd = global.SCROLL_SPEED;
    // Temporary test helper: hold Tab to fast-forward scroll across milestones
    if (keyboard_check(vk_tab)) spd = 8.0;

    global.scroll_x += spd;

    // Hold at the Big Core boss arena ($0D00) until Big Core is defeated (Step 11)
    if (!global.boss_defeated && global.scroll_x >= global.SC_BOSS_STOP)
    {
        global.scroll_x = global.SC_BOSS_STOP;
        global.scroll_frozen = true;
    }
    else if (global.scroll_x >= global.SC_STAGE_END)
    {
        global.scroll_x = global.SC_STAGE_END;
        global.scroll_frozen = true;
    }
}
sc_now = floor(global.scroll_x);

// $0400 (1024): Stage 1 main BGM
if (sc_prev < global.SC_STAGE1_BGM && sc_now >= global.SC_STAGE1_BGM)
{
    scr_play_bgm(snd_bgm_stage1, true, global.LOOP_S1_S, global.LOOP_S1_E);
}

// $0C00 (3072): Boss BGM + twin-volcano rumble
if (sc_prev < global.SC_VOLCANO_STOP && sc_now >= global.SC_VOLCANO_STOP)
{
    scr_play_bgm(snd_bgm_boss, true, global.LOOP_BOSS_S, global.LOOP_BOSS_E);
    if (global.rumble_inst != noone)
    {
        audio_stop_sound(global.rumble_inst);
    }
    global.rumble_inst = audio_play_sound(snd_sfx_volcano_rumble, 8, true);
}

// $0D00 (3328): Stop volcano rumble on reaching Big Core arena; boss BGM keeps
// looping seamlessly without restarting until Big Core is defeated (Step 11).
if (sc_prev < global.SC_BOSS_STOP && sc_now >= global.SC_BOSS_STOP)
{
    if (global.rumble_inst != noone)
    {
        audio_stop_sound(global.rumble_inst);
        global.rumble_inst = noone;
    }
}

// $0D1F (3359): Restart Beginning of the History after Big Core is defeated
if (global.boss_defeated && sc_prev < global.SC_POST_BOSS_BGM && sc_now >= global.SC_POST_BOSS_BGM)
{
    scr_play_bgm(snd_bgm_stage_intro, true, global.LOOP_INTRO_S, global.LOOP_INTRO_E);
}

// 5. Update Vic Viper & keep intro+loop BGM / fade-outs running (even when frozen)
scr_player_step();
scr_fx_step();
