/// obj_player — Draw Event (depth = 0)

var step_idx, shield_spr;

if (!alive)
{
    // PRG $C0FA: frames 0, 1, 2, 3, 3 at 10 frames/step (hidden after 50 frames)
    step_idx = floor(death_timer / 10);
    if (step_idx < 5)
    {
        if (step_idx > 3) step_idx = 3;
        draw_sprite(spr_player_death, step_idx, floor(x), floor(y));
    }
    exit;
}

// Options (up to 2)
if (global.options >= 1)
{
    draw_sprite(spr_option, opt_frame, floor(opt_x[0]), floor(opt_y[0]));
}
if (global.options >= 2)
{
    draw_sprite(spr_option, opt_frame, floor(opt_x[1]), floor(opt_y[1]));
}

// Vic Viper
draw_sprite(spr_vic_viper, bank_frame, floor(x), floor(y));

// Front shield (blue HP 2..5, red warning HP 1)
if (global.shield_hp > 0)
{
    if (global.shield_hp == 1) shield_spr = spr_shield_red;
    else shield_spr = spr_shield_blue;
    draw_sprite(shield_spr, shield_frame, floor(x), floor(y));
}
