/// scr_spawner_step()
// Drives the 61 Step 8 air-only records projected from the ROM table ($A7D0).
// Each record preserves spawn pixel, enemy type/color, count, spacing and delay.
var sc, i, inst;
sc = floor(global.scroll_x);

if (global.spawn_pending <= 0 && global.spawn_cursor < global.air_spawn_count && sc >= global.air_spawn_at[global.spawn_cursor])
{
    i = global.spawn_cursor;
    global.spawn_cursor += 1;
    global.spawn_pending = global.air_spawn_n[i];
    global.spawn_wait = 0;
    global.spawn_type = global.air_spawn_type[i];
    global.spawn_red = global.air_spawn_red[i];
    global.spawn_x = global.air_spawn_x[i];
    global.spawn_y = global.air_spawn_y[i];
    global.spawn_dy = global.air_spawn_dy[i];
    global.spawn_delay = global.air_spawn_delay[i];
}

if (global.spawn_pending > 0)
{
    if (global.spawn_wait > 0)
    {
        global.spawn_wait -= 1;
    }
    else
    {
        inst = scr_spawn_enemy(global.spawn_type, global.spawn_x, global.spawn_y, global.spawn_red);
        if (instance_exists(inst))
        {
            global.spawn_pending -= 1;
            global.spawn_y += global.spawn_dy;
            global.spawn_wait = global.spawn_delay;
        }
    }
}

// Secret collision bonuses ($29 at $05F0 / $27 at $0A68).
if (!global.bonus_5000_spawned && sc >= 1520)
{
    global.bonus_5000_spawned = true;
    inst = scr_spawn_enemy(global.ET_SECRET_5000, 240, 164, false);
    if (instance_exists(inst)) { inst.is_secret = true; inst.depth = -25; }
}
if (!global.bonus_1up_spawned && sc >= 2664)
{
    global.bonus_1up_spawned = true;
    inst = scr_spawn_enemy(global.ET_SECRET_1UP, 240, 96, false);
    if (instance_exists(inst)) { inst.is_secret = true; inst.depth = -25; }
}
