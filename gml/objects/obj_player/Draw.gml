/// obj_player — Draw Event (depth = 0 alive; -10 during death explosion)
// Draws active Options, Vic Viper (with baked-in NES thruster tile $DF), or the
// 4-frame death explosion, snapped to integer pixels on the 256x240 grid.

var step_idx;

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

// Active Option orbs (up to 2, drawn behind Vic Viper; alternates every 8 frames)
if (global.options >= 1)
{
    draw_sprite(spr_option, opt_frame, floor(opt_x[0]), floor(opt_y[0]));
}
if (global.options >= 2)
{
    draw_sprite(spr_option, opt_frame, floor(opt_x[1]), floor(opt_y[1]));
}

draw_sprite(spr_vic_viper, bank_frame, floor(x), floor(y));
