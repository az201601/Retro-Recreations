/// scr_player_step()
// Updates Vic Viper movement, vertical banking, and death timer (PRG $9FFC-$A0C7, $C0FA).
// (Option trail, weapons, and shield are added in Steps 6-7.)

var pl, spd, mx, my;

if (!instance_exists(global.player_inst))
{
    exit;
}

pl = global.player_inst;

if (!pl.alive)
{
    pl.death_timer += 1;
    exit;
}

// 1. Speed & independent X/Y movement (PRG $A00B: min(speed_lvl + 2, 16) * 0.5 px/f)
//    No diagonal normalization — matches the NES ROM.
spd = min(global.speed_lvl + 2, global.PL_MAX_SPEED_NUM) * 0.5;
mx = 0;
my = 0;
if ((global.in_held & 1) != 0) mx += 1; // Right
if ((global.in_held & 2) != 0) mx -= 1; // Left
if ((global.in_held & 4) != 0) my += 1; // Down
if ((global.in_held & 8) != 0) my -= 1; // Up

if (mx != 0)
{
    pl.x = clamp(pl.x + mx * spd, global.PL_MIN_X, global.PL_MAX_X);
}
if (my != 0)
{
    pl.y = clamp(pl.y + my * spd, global.PL_MIN_Y, global.PL_MAX_Y);
}

// 2. Vertical bank animation (PRG $A0BA: 8-frame delay, 0=neutral, 1=down, 2=up)
if (my < 0)
{
    if (pl.tilt_dir != -1)
    {
        pl.tilt_dir = -1;
        pl.tilt_timer = global.PL_TILT_FRAMES;
    }
    if (pl.tilt_timer > 0)
    {
        pl.tilt_timer -= 1;
    }
    if (pl.tilt_timer == 0)
    {
        pl.bank_frame = 2;
    }
    else
    {
        pl.bank_frame = 0;
    }
}
else if (my > 0)
{
    if (pl.tilt_dir != 1)
    {
        pl.tilt_dir = 1;
        pl.tilt_timer = global.PL_TILT_FRAMES;
    }
    if (pl.tilt_timer > 0)
    {
        pl.tilt_timer -= 1;
    }
    if (pl.tilt_timer == 0)
    {
        pl.bank_frame = 1;
    }
    else
    {
        pl.bank_frame = 0;
    }
}
else
{
    pl.tilt_dir = 0;
    pl.tilt_timer = global.PL_TILT_FRAMES;
    pl.bank_frame = 0;
}
