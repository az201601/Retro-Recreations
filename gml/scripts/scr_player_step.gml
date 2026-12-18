/// scr_player_step()
// Updates Vic Viper movement, banking, 24-slot Option trail, firing, and all 9 player shots.
// Matches PRG $9FFC-$A27F and $C0FA.

var pl, spd, mx, my, idx1, idx2;
var a_press, a_held, fired_any, oidx, ox, oy, sa, sb, sm, st_a, skip_b;
var i, s, kill_s, sx_probe;

if (instance_exists(global.player_inst) && global.player_inst.alive)
{
    pl = global.player_inst;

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
        if (pl.tilt_timer > 0) pl.tilt_timer -= 1;
        if (pl.tilt_timer == 0) pl.bank_frame = 2; else pl.bank_frame = 0;
    }
    else if (my > 0)
    {
        if (pl.tilt_dir != 1)
        {
            pl.tilt_dir = 1;
            pl.tilt_timer = global.PL_TILT_FRAMES;
        }
        if (pl.tilt_timer > 0) pl.tilt_timer -= 1;
        if (pl.tilt_timer == 0) pl.bank_frame = 1; else pl.bank_frame = 0;
    }
    else
    {
        pl.tilt_dir = 0;
        pl.tilt_timer = global.PL_TILT_FRAMES;
        pl.bank_frame = 0;
    }

    // 3. 24-slot circular Option history (advances whenever any D-pad bit is held,
    //    PRG $A080/$A2A9: AND #$0F, offsets -11 and -22 movement frames).
    if ((global.in_held & 15) != 0)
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

    // Independent Option pulse counters (PRG $A0C8-$A0DE: $0141,X ticks only once
    // that Option is owned, so Options acquired at different times pulse out of phase).
    if (global.options >= 1)
    {
        pl.opt_anim[0] = (pl.opt_anim[0] + 1) & 255;
        pl.opt_frame[0] = (pl.opt_anim[0] >> 3) & 1;
    }
    if (global.options >= 2)
    {
        pl.opt_anim[1] = (pl.opt_anim[1] + 1) & 255;
        pl.opt_frame[1] = (pl.opt_anim[1] >> 3) & 1;
    }
    pl.shield_frame = (global.frame_count >> 2) & 3; // 4 frames/subimage

    // 4. Firing (PRG $A108-$A16E):
    //    - Iterates emitters from active Options down to ship (0..2).
    //    - Tap A fires immediately; hold A repeats every autofire_delay (20 or 4).
    //    - Normal & Laser get up to 2 shots per emitter (slots A & B alternate on hold,
    //      or rapid-fire on consecutive taps).
    //    - Double fires 1 straight (A) + 1 diagonal-up (B) simultaneously per emitter.
    //    - Missile fires whenever A is held and slot M is empty (no separate SFX).
    a_press = ((global.in_press & 128) != 0);
    a_held = ((global.in_held & 128) != 0);
    fired_any = false;

    if (global.weapon == global.WPN_LASER)
    {
        st_a = global.SHOT_LASER;
    }
    else
    {
        st_a = global.SHOT_NORMAL;
    }

    for (oidx = clamp(global.options, 0, global.OPT_MAX); oidx >= 0; oidx -= 1)
    {
        if (oidx == 0)
        {
            ox = pl.x;
            oy = pl.y;
        }
        else
        {
            ox = pl.opt_x[oidx - 1];
            oy = pl.opt_y[oidx - 1];
        }
        sa = oidx;
        sb = oidx + 3;
        sm = oidx + 6;
        skip_b = false;

        if (pl.fire_cd_a[oidx] > 0) pl.fire_cd_a[oidx] -= 1;
        if (pl.fire_cd_b[oidx] > 0) pl.fire_cd_b[oidx] -= 1;

        if (!instance_exists(global.pshot_slot[sa]) && (a_press || (a_held && pl.fire_cd_a[oidx] <= 0)))
        {
            scr_fire_player_weapon(sa, ox, oy, st_a);
            pl.fire_cd_a[oidx] = global.autofire_delay;
            fired_any = true;
            if (global.weapon != global.WPN_DOUBLE)
            {
                pl.fire_cd_b[oidx] = global.autofire_delay;
                skip_b = true;
            }
        }

        if (!skip_b && !instance_exists(global.pshot_slot[sb]) && (a_press || (a_held && pl.fire_cd_b[oidx] <= 0)))
        {
            scr_fire_player_weapon(sb, ox, oy, global.weapon);
            pl.fire_cd_b[oidx] = global.autofire_delay;
            fired_any = true;
            if (global.weapon != global.WPN_DOUBLE)
            {
                pl.fire_cd_a[oidx] = global.autofire_delay;
            }
        }

        if (global.has_missile > 0 && a_held && !instance_exists(global.pshot_slot[sm]))
        {
            scr_fire_player_weapon(sm, ox, oy + 6, global.SHOT_MISSILE);
        }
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
else if (instance_exists(global.player_inst) && !global.player_inst.alive)
{
    global.player_inst.death_timer += 1;
}

// 5. Move and cull all 9 active player shots (continues while dying; PRG $A175-$A234, $C2C4)
for (i = 0; i < global.PSHOT_MAX; i += 1)
{
    s = global.pshot_slot[i];
    if (!instance_exists(s)) continue;
    kill_s = false;

    if (s.s_type == global.SHOT_MISSILE)
    {
        // PRG $A182/$C3AF: probe ground at (x, y + 4)
        if (scr_tile_solid(s.x, s.y + 4) != 0)
        {
            // PRG $A190: check wall ahead at (x + 8, y - 4)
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
        sx_probe = s.x + 11; // PRG $C3C8 (+10 with C=1)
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
