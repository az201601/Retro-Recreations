/// scr_game_step()
// Master 60 Hz frame update driven by obj_game (Step 2: input, pause, HUD test, scroll).

var cur, spd;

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

// 3. Pause toggle on Start / Enter (NES Gradius freezes silently until Step 3 adds $3B SFX)
if ((global.in_press & 16) != 0)
{
    global.paused = !global.paused;
    exit;
}

if (global.paused)
{
    exit;
}

global.frame_count += 1;

// Temporary test helpers (removed once real gameplay drives these in later steps):
//   1 = cycle power-up cursor (0..6) & add 500 pts (verifies orange strip + digits)
//   2 = toggle 1P GAME OVER banner (verifies spr_hud_gameover alignment)
if (keyboard_check_pressed(ord("1")))
{
    global.cursor = (global.cursor + 1) mod 7;
    global.score_val = min(global.score_val + 500, global.MAX_SCORE);
}
if (keyboard_check_pressed(ord("2")))
{
    if (global.gstate == global.GS_PLAY) global.gstate = global.GS_GAMEOVER;
    else global.gstate = global.GS_PLAY;
}

// 4. Advance Stage 1 playfield scroll at exact NES 0.5 px/frame
if (!global.scroll_frozen)
{
    spd = global.SCROLL_SPEED;
    // Temporary test helper: hold Tab to fast-forward scroll
    if (keyboard_check(vk_tab)) spd = 8.0;

    global.scroll_x += spd;
    if (global.scroll_x >= global.SC_STAGE_END)
    {
        global.scroll_x = global.SC_STAGE_END;
        global.scroll_frozen = true;
    }
}
