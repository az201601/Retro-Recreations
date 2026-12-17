/// scr_player_step()
// Updates Vic Viper movement, banking, 24-slot Option trail, firing, and all 9 player shots.
// Matches PRG $9FFC-$A2BF.

var pl, spd, mx, my, moved, idx1, idx2, want_fire, fired_any, i, s, kill_s, sx_probe;

if (instance_exists(global.player_inst) && global.player_inst.alive)
{
    pl = global.player_inst;

    // 1. Speed & independent X/Y movement (PRG $A00B: min(lvl+2, 16) * 0.5 px/f)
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

    // 2. Vertical bank animation (PRG $A0BA: 8f ramp, 0=neutral, 1=down, 2=up)
    if (my < 0)
    {
        if (pl.tilt_dir != -1) { pl.tilt_dir = -1; pl.tilt_timer = global.PL_TILT_FRAMES; }
        if (pl.tilt_timer > 0) pl.tilt_timer -= 1;
        if (pl.tilt_timer == 0) pl.bank_frame = 2; else pl.bank_frame = 0;
    }
    else if (my > 0)
    {
        if (pl.tilt_dir != 1) { pl.tilt_dir = 1; pl.tilt_timer = global.PL_TILT_FRAMES; }
        if (pl.tilt_timer > 0) pl.tilt_timer -= 1;
        if (pl.tilt_timer == 0) pl.bank_frame = 1; else pl.bank_frame = 0;
    }
    else
    {
        pl.tilt_dir = 0;
        pl.tilt_timer = global.PL_TILT_FRAMES;
        pl.bank_frame = 0;
    }

    // 3. 24-slot circular Option history (advances ONLY while any D-pad bit is held, PRG $A080)
    moved = (mx != 0 || my != 0);
    if (moved)
    {
        pl.trail_head = (pl.trail_head + 1) mod global.OPT_TRAIL_LEN;
        pl.trail_x[pl.trail_head] = pl.x;
        pl.trail_y[pl.trail_head] = pl.y;
    }
    idx1 = (pl.trail_head - global.OPT_TRAIL_GAP + global.OPT_TRAIL_LEN) mod global.OPT_TRAIL_LEN;
    idx2 = (pl.trail_head - global.OPT_TRAIL_GAP * 2 + global.OPT_TRAIL_LEN * 2) mod global.OPT_TRAIL_LEN;
    pl.opt_x[0] = pl.trail_x[idx1];
    pl.opt_y[0] = pl.trail_y[idx1];
    pl.opt_x[1] = pl.trail_x[idx2];
    pl.opt_y[1] = pl.trail_y[idx2];

    // Option & shield visual animation counters
    pl.opt_frame = (global.frame_count >> 3) & 1;     // Every 8 frames
    pl.shield_frame = (global.frame_count >> 2) & 3;  // Every 4 frames

    // 4. Firing: tap fires immediately, hold repeats every global.autofire_delay (20 or 4)
    want_fire = false;
    if ((global.in_press & 128) != 0)
    {
        want_fire = true;
        pl.fire_cd = global.autofire_delay;
    }
    else if ((global.in_held & 128) != 0)
    {
        pl.fire_cd -= 1;
        if (pl.fire_cd <= 0)
        {
            want_fire = true;
            pl.fire_cd = global.autofire_delay;
        }
    }
    else
    {
        pl.fire_cd = 0;
    }

    if (want_fire)
    {
        fired_any = scr_fire_player_weapon(0, pl.x, pl.y, false);
        if (global.options >= 1)
        {
            if (scr_fire_player_weapon(1, pl.opt_x[0], pl.opt_y[0], false)) fired_any = true;
        }
        if (global.options >= 2)
        {
            if (scr_fire_player_weapon(2, pl.opt_x[1], pl.opt_y[1], false)) fired_any = true;
        }
        if (fired_any)
        {
            if (global.weapon == global.WPN_LASER)
            {
                audio_play_sound(snd_sfx_laser, 4, false);
            }
            else
            {
                audio_play_sound(snd_sfx_shot, 4, false);
            }
        }
    }
}
else if (instance_exists(global.player_inst) && !global.player_inst.alive)
{
    // Advance death animation (PRG $C0FA: 0,1,2,3,3 at 10 frames/step)
    pl = global.player_inst;
    pl.death_timer += 1;
}

// 5. Move and cull all 9 active player shots (PRG $A168-$A23F, $C2C4)
for (i = 0; i < 9; i += 1)
{
    s = global.pshot_slot[i];
    if (!instance_exists(s)) continue;
    kill_s = false;

    if (s.s_type == global.SHOT_MISSILE)
    {
        // PRG $A182: probe ground at (x, y + 4)
        if (scr_tile_solid(s.x, s.y + 4) != 0)
        {
            // Check wall ahead at (x + 8, y - 4)
            if (scr_tile_solid(s.x + 8, s.y - 4) != 0)
            {
                kill_s = true;
            }
            else
            {
                s.on_ground = true;
                s.vx = 2.0;
                s.vy = 0;
                s.x += s.vx;
            }
        }
        else
        {
            s.on_ground = false;
            s.vx = 0.5;
            s.vy = 2.0;
            s.x += s.vx;
            s.y += s.vy;
        }
        if (s.y >= 200 || s.x >= 248) kill_s = true;
    }
    else if (s.s_type == global.SHOT_LASER)
    {
        s.x += s.vx;
        sx_probe = s.x + 11; // PRG $C2D3 (+10 with C=1)
        if (s.x >= 240 || scr_tile_solid(sx_probe, s.y) != 0) kill_s = true;
    }
    else if (s.s_type == global.SHOT_DOUBLE)
    {
        s.x += s.vx;
        s.y += s.vy;
        if (s.y < 16 || s.x >= 248 || scr_tile_solid(s.x, s.y) != 0) kill_s = true;
    }
    else
    {
        s.x += s.vx;
        if (s.x >= 248 || scr_tile_solid(s.x, s.y) != 0) kill_s = true;
    }

    if (kill_s)
    {
        global.pshot_slot[i] = noone;
        with (s) instance_destroy();
    }
}
