/// scr_game_step()
// Master deterministic 60 Hz frame update driven by obj_game (matches PRG $9A5E).

var cur, sc_prev, sc_now, scr_idx, bc, i, en_any;

// ------------------------------------------------------------------
// 0. Optional F1 window scale cycling (1x / 2x / 3x / 4x crisp NES)
// ------------------------------------------------------------------
if (keyboard_check_pressed(vk_f1))
{
    global.win_scale += 1;
    if (global.win_scale > 4) global.win_scale = 1;
    window_set_size(global.SCREEN_W * global.win_scale, global.SCREEN_H * global.win_scale);
}

// ------------------------------------------------------------------
// 1. Read keyboard into NES joypad bitmask ($08 / $0C):
//    bit 0=R, 1=L, 2=D, 3=U, 4=Start, 6=B (Power-Up), 7=A (Fire)
// ------------------------------------------------------------------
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

// ------------------------------------------------------------------
// 2. Pause toggle & Konami code (PRG $9760-$97B5: UUDDLRLRBA)
// ------------------------------------------------------------------
if ((global.in_press & 16) != 0)
{
    if (global.gstate == global.GS_STAGE_CLEAR || global.gstate == global.GS_GAMEOVER)
    {
        scr_init_game();
        exit;
    }
    if (global.gstate != global.GS_DYING)
    {
        global.paused = !global.paused;
        global.konami_idx = 0;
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
    // Detect Konami code input while paused (ignores Start bit 16 -> mask 239)
    if ((global.in_press & 239) != 0)
    {
        if (global.in_press == global.KONAMI[global.konami_idx])
        {
            global.konami_idx += 1;
            if (global.konami_idx >= 10)
            {
                global.konami_idx = 0;
                if (global.konami_uses >= 0)
                {
                    global.konami_uses -= 1;
                    global.shield_hp = global.SHIELD_MAX_HP;
                    global.has_missile = 1;
                    global.speed_lvl = 1;
                    global.options = global.OPT_MAX;
                    audio_play_sound(snd_sfx_powerup, 10, false);
                }
            }
        }
        else
        {
            global.konami_idx = 0;
        }
    }
    exit;
}

global.frame_count += 1;

// ------------------------------------------------------------------
// 3. Death / Game Over / Stage Clear timers
// ------------------------------------------------------------------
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
            with (obj_player) instance_destroy();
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
        if (global.state_timer == 0)
        {
            // No title screen yet: restart fresh on Enter (or auto-restart via button)
        }
    }
    if (keyboard_check_pressed(ord("R")))
    {
        scr_init_game();
    }
    exit;
}

if (global.gstate == global.GS_STAGE_CLEAR)
{
    if (keyboard_check_pressed(ord("R")))
    {
        scr_init_game();
    }
    exit;
}

// ------------------------------------------------------------------
// 4. Scroll & Stage 1 milestone progression (PRG $834F, $98EE, $9A3D)
// ------------------------------------------------------------------
sc_prev = floor(global.scroll_x);
if (!global.scroll_frozen)
{
    global.scroll_x += global.SCROLL_SPEED;
}
sc_now = floor(global.scroll_x);

// Update even-screen checkpoint (0, 2, 4, 6, 8 -> scroll_x 0..2048; PRG $9910)
scr_idx = sc_now >> 8;
if ((scr_idx & 1) == 0 && scr_idx <= 8 && scr_idx > global.checkpoint_screen)
{
    global.checkpoint_screen = scr_idx;
}

// $0400 (1024): Stage 1 main BGM
if (sc_prev < global.SC_STAGE1_BGM && sc_now >= global.SC_STAGE1_BGM)
{
    scr_play_bgm(snd_bgm_stage1, true, global.LOOP_S1_S, global.LOOP_S1_E);
}

// $0C00 (3072): Twin volcano stop (PRG $9A3D)
if (global.gstate == global.GS_PLAY && sc_now >= global.SC_VOLCANO_STOP)
{
    global.scroll_x = global.SC_VOLCANO_STOP;
    global.scroll_frozen = true;
    global.spawner_enabled = false;
    global.gstate = global.GS_VOLCANO_WAIT;
    global.volcano_timer = global.VOLC_HI[clamp(global.rank, 0, 7)] * 256;
    global.volcano_idx = 0;
    scr_play_bgm(snd_bgm_boss, true, global.LOOP_BOSS_S, global.LOOP_BOSS_E);
    global.rumble_inst = audio_play_sound(snd_sfx_volcano_rumble, 8, true);
}

// Wait for eruption timer + all remaining volcano rocks to clear
if (global.gstate == global.GS_VOLCANO_WAIT && global.volcano_timer <= 0)
{
    if (global.rumble_inst != noone)
    {
        audio_stop_sound(global.rumble_inst);
        global.rumble_inst = noone;
    }
    en_any = false;
    for (i = 0; i < 10; i += 1)
    {
        if (instance_exists(global.enemy_slot[i]))
        {
            en_any = true;
            break;
        }
    }
    if (!en_any)
    {
        global.gstate = global.GS_POST_VOLCANO;
        global.scroll_frozen = false;
    }
}

// $0D00 (3328): Big Core boss stop
if (global.gstate == global.GS_POST_VOLCANO && sc_now >= global.SC_BOSS_STOP)
{
    global.scroll_x = global.SC_BOSS_STOP;
    global.scroll_frozen = true;
    global.gstate = global.GS_BOSS;
    bc = instance_create(240, 100, obj_big_core);
    global.boss_inst = bc;
}

// $0D1F (3359): Restart Challenger 1985 after boss
if (global.gstate == global.GS_POST_BOSS && sc_prev < global.SC_POST_BOSS_BGM && sc_now >= global.SC_POST_BOSS_BGM)
{
    scr_play_bgm(snd_bgm_stage_intro, true, global.LOOP_INTRO_S, global.LOOP_INTRO_E);
}

// $0E00 (3584): End of Stage 1
if (global.gstate == global.GS_POST_BOSS && sc_now >= global.SC_STAGE_END)
{
    global.scroll_x = global.SC_STAGE_END;
    global.scroll_frozen = true;
    global.gstate = global.GS_STAGE_CLEAR;
    exit;
}

// ------------------------------------------------------------------
// 5. Subsystem ticks in deterministic NES frame order
// ------------------------------------------------------------------
scr_spawner_step();
scr_enemy_bullets_step();
scr_player_step();
scr_enemies_step();
scr_collisions_step();
scr_powerup_activate();
scr_fx_step();
scr_update_rank();
