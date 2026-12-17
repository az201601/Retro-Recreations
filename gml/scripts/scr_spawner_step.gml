/// scr_spawner_step()
// Advances the ROM Stage 1 spawn table (PRG $A2C0-$A3D7), updates active waves,
// and drives the twin-volcano rock spawner (PRG $C413-$C4F3).

var sc_int, kind, et, st, cnt, sx, sy, del, dy, flg, wgrp, i, rock, seq_byte, nib, rx, rvy;

// 1. Twin-volcano rock spawner (runs during GS_VOLCANO_WAIT, PRG $C413)
if (global.gstate == global.GS_VOLCANO_WAIT)
{
    if (global.volcano_timer > 0)
    {
        global.volcano_timer -= 1;
        if ((global.frame_count & 3) == 0) // Every 4 frames
        {
            i = global.volcano_idx & 63;
            seq_byte = global.volc_seq[i >> 1];
            if ((i & 1) == 0)
            {
                nib = (seq_byte >> 4) & 15;
                rx = 56;  // Left volcano ($38)
            }
            else
            {
                nib = seq_byte & 15;
                rx = 184; // Right volcano ($B8)
            }

            rvy = global.volc_vy[nib];
            // Ramp-up reduction on first 30 rocks (PRG $C4A9-$C4BD)
            if (global.volcano_idx < 30) rvy -= 2;
            if (global.volcano_idx < 10) rvy -= 2;
            if (rvy < 1) rvy = 1;

            rock = scr_spawn_enemy(-1, global.ET_VOLCANO_ROCK, 0, rx, 144, 0, 0);
            if (instance_exists(rock))
            {
                rock.vx = global.volc_vx[nib];
                rock.vy = -rvy;
                rock.grav = global.volc_gr[nib] / 256.0;
            }
            global.volcano_idx += 1;
        }
    }
    exit;
}

if (!global.spawner_enabled)
{
    exit;
}

// 2. Consume spawn entries whose scroll_x <= current integer scroll_x
sc_int = floor(global.scroll_x);
while (global.spawn_ptr < global.s1_spawn_count && global.sp_sc[global.spawn_ptr] <= sc_int)
{
    kind = global.sp_kind[global.spawn_ptr];
    et   = global.sp_et[global.spawn_ptr];
    st   = global.sp_st[global.spawn_ptr];
    cnt  = global.sp_cnt[global.spawn_ptr];
    sx   = global.sp_x[global.spawn_ptr];
    sy   = global.sp_y[global.spawn_ptr];
    del  = global.sp_del[global.spawn_ptr];
    dy   = global.sp_dy[global.spawn_ptr];
    flg  = global.sp_flg[global.spawn_ptr];
    global.spawn_ptr += 1;

    if (kind == 0)
    {
        // Single entity spawn
        scr_spawn_enemy(-1, et, st, sx, sy, flg, 0);
    }
    else
    {
        // Wave spawn (overwrites active wave generator; toggle group 2/3 when cnt >= 4)
        global.wave_rem = cnt;
        global.wave_total = cnt;
        global.wave_delay_cfg = del;
        global.wave_delay = 1; // Fire first member immediately
        global.wave_et = et;
        global.wave_st = st;
        global.wave_x = sx;
        global.wave_y = sy;
        global.wave_dy = dy;
        global.wave_flg = flg;
        if (cnt >= 4)
        {
            if (global.wave_grp_toggle == 2) global.wave_grp_toggle = 3;
            else global.wave_grp_toggle = 2;
            global.wave_grp_rem[global.wave_grp_toggle] = cnt;
        }
    }
}

// 3. Emit queued wave members
if (global.wave_rem > 0)
{
    global.wave_delay -= 1;
    if (global.wave_delay <= 0)
    {
        global.wave_delay = max(1, global.wave_delay_cfg);
        wgrp = 0;
        if (global.wave_total >= 4)
        {
            wgrp = global.wave_grp_toggle;
        }
        scr_spawn_enemy(-1, global.wave_et, global.wave_st, global.wave_x, global.wave_y, global.wave_flg, wgrp);
        global.wave_y = (global.wave_y + global.wave_dy) & 255;
        global.wave_rem -= 1;
    }
}
