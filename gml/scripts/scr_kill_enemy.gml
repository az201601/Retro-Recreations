/// scr_kill_enemy(inst, from_blue_capsule)
// Destroys a Stage 1 enemy instance, awards score, spawns explosion,
// and drops a capsule if it was red OR the final survivor of a 4+ enemy wave.
// Matches PRG $C050-$C0CA + $B4A0-$B4DD.

var en, is_blue_clear, drop_cap, ex, ey, et, sfx, exp_t, pts;
en = argument0;
is_blue_clear = argument1;

if (!instance_exists(en))
{
    exit;
}

ex = en.x;
ey = en.y;
et = en.etype;
sfx = en.exp_sfx;
exp_t = en.exp_type;
pts = en.score_pts;

// Clear from slot array
if (en.slot >= 0 && en.slot < 10 && global.enemy_slot[en.slot] == en)
{
    global.enemy_slot[en.slot] = noone;
}

// Track red or wave-completion capsule drop (not suppressed by blue capsule clear)
drop_cap = false;
if (en.is_red && !is_blue_clear)
{
    drop_cap = true;
}
if (en.wave_grp == 2 || en.wave_grp == 3)
{
    global.wave_grp_rem[en.wave_grp] -= 1;
    if (global.wave_grp_rem[en.wave_grp] <= 0 && !is_blue_clear)
    {
        drop_cap = true;
    }
}

// Track Stage 1 hatch kills for secret warp condition (PRG $C08E)
if (et == global.ET_HATCH_FLOOR || et == global.ET_HATCH_CEIL)
{
    if (global.stage == 0 && (floor(global.score_val / 1000) mod 2) == 0)
    {
        global.hatches_killed_even += 1;
        if (global.hatches_killed_even >= 4)
        {
            global.warp_ready = true;
        }
    }
}

with (en) instance_destroy();

scr_add_score(pts);
scr_spawn_explosion(ex, ey, exp_t);
if (!is_blue_clear)
{
    audio_play_sound(sfx, 5, false);
}
if (drop_cap)
{
    scr_spawn_capsule(ex, ey);
}
