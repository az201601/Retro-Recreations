/// obj_player — Draw Event (depth = 0 alive; -10 during death explosion)
// Draws active Options, Vic Viper (with baked-in NES thruster tile $DF), front Shield,
// or the 4-frame death explosion, snapped to integer pixels on the 256x240 grid.

var step_idx, shield_spr;

if (!alive)
{
    // PRG $C0FA: frames 0, 1, 2, 3, 3 at 10 frames/step (hidden after frame 50)
    step_idx = floor(death_timer / 10);
    if (step_idx < 5)
    {
        if (step_idx > 3) step_idx = 3;
        draw_sprite(spr_player_death, step_idx, floor(x), floor(y));
    }
    exit;
}

// Active Option orbs (up to 2, drawn behind Vic Viper; each pulses independently every 8f)
if (global.options >= 1)
{
    draw_sprite(spr_option, opt_frame[0], floor(opt_x[0]), floor(opt_y[0]));
}
if (global.options >= 2)
{
    draw_sprite(spr_option, opt_frame[1], floor(opt_x[1]), floor(opt_y[1]));
}

draw_sprite(spr_vic_viper, bank_frame, floor(x), floor(y));

// Front Shield (blue HP 2..5, red warning HP 1; 4f/frame; behind foreground trees)
if (global.shield_hp > 0)
{
    if (global.shield_hp == 1)
    {
        shield_spr = spr_shield_red;
    }
    else
    {
        shield_spr = spr_shield_blue;
    }
    draw_sprite(shield_spr, shield_frame, floor(x), floor(y));
}
