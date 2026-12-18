/// scr_game_step()
// Master 60 Hz frame update driven by obj_game (Step 6: shooting, weapons, Options).

var cur, spd, sc_prev, sc_now, scr_idx, cp_scr;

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

// 2. Restart a fresh game at any time
if (keyboard_check_pressed(ord("R")))
{
    scr_init_game();
    exit;
}

// 3. Start / Enter: restart from Game Over, or toggle pause during play (PRG $9760)
if ((global.in_press & 16) != 0)
{
    if (global.gstate == global.GS_GAMEOVER)
    {
        scr_init_game();
        exit;
    }
    if (global.gstate != global.GS_DYING)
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
}

if (global.paused)
{
    exit;
}

global.frame_count += 1;

// 4. Death sequence & Game Over states (PRG $C1E0, $980E)
if (global.gstate == global.GS_DYING)
{
    scr_player_step();
    scr_fx_step();
    global.state_timer -= 1;
    if (global.state_timer <= 0)
    {
        if (global.lives_val <= 0)
        {
            global.gstate = global.GS_GAMEOVER;
            global.state_timer = global.GAMEOVER_DELAY;
            with (obj_player)
            {
                instance_destroy();
            }
            global.player_inst = noone;
            scr_play_bgm(snd_bgm_game_over, false, 0, 0);
        }
        else
        {
            global.lives_val -= 1;
            scr_init_checkpoint();
        }
    }
    exit;
}

if (global.gstate == global.GS_GAMEOVER)
{
    scr_fx_step();
    if (global.state_timer > 0)
    {
        global.state_timer -= 1;
    }
    exit;
}

// Temporary Step 6 test helpers (removed in Step 7 once capsules & gauge activation arrive):
//   top-row 6 = cycle primary weapon (Normal -> Double -> Laser)
//   top-row 7 = toggle Missile
//   top-row 8 = cycle Options (0 -> 1 -> 2)
if (keyboard_check_pressed(ord("6")))
{
    if (global.weapon == global.WPN_NORMAL) global.weapon = global.WPN_DOUBLE;
    else if (global.weapon == global.WPN_DOUBLE) global.weapon = global.WPN_LASER;
    else global.weapon = global.WPN_NORMAL;
}
if (keyboard_check_pressed(ord("7")))
{
    global.has_missile = 1 - global.has_missile;
}
if (keyboard_check_pressed(ord("8")))
{
    global.options = (global.options + 1) mod (global.OPT_MAX + 1);
}

// 5. Advance Stage 1 playfield scroll, checkpoints & ROM music milestones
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

// Save even-screen checkpoint in {0, 2, 4, 6, 8} (scroll_x 0..2048; PRG $97BB)
scr_idx = sc_now >> 8;
cp_scr = min(scr_idx - (scr_idx & 1), global.CP_MAX_SCREEN);
if (cp_scr > global.checkpoint_screen)
{
    global.checkpoint_screen = cp_scr;
}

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

// 6. Update Vic Viper, terrain collision & BGM loops/fade-outs
scr_player_step();
scr_collisions_step();
scr_fx_step();
