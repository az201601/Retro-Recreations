/// scr_game_step()
// Master 60 Hz frame update driven by obj_game (Step 1: scale + scroll).

var spd;

// Cycle crisp integer window scale (1x / 2x / 3x / 4x)
if (keyboard_check_pressed(vk_f1))
{
    global.win_scale += 1;
    if (global.win_scale > 4) global.win_scale = 1;
    window_set_size(global.SCREEN_W * global.win_scale, global.SCREEN_H * global.win_scale);
}

// Restart scroll from the beginning
if (keyboard_check_pressed(ord("R")))
{
    scr_init_game();
    exit;
}

// Advance Stage 1 playfield scroll at exact NES 0.5 px/frame
if (!global.scroll_frozen)
{
    spd = global.SCROLL_SPEED;
    // Temporary Step 1 test helper: hold Tab to fast-forward past x=2048 & x=3584
    if (keyboard_check(vk_tab)) spd = 8.0;

    global.scroll_x += spd;
    if (global.scroll_x >= global.SC_STAGE_END)
    {
        global.scroll_x = global.SC_STAGE_END;
        global.scroll_frozen = true;
    }
}
