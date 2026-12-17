/// scr_fire_player_weapon(origin_idx, ox, oy, fire_missile_only)
// Spawns player or Option shots into the 9-slot ROM pool (PRG $A100-$A1C0):
//   Slots 0..2: Primary shot A (0=ship, 1=opt1, 2=opt2)
//   Slots 3..5: Primary shot B / Double diagonal-up (3=ship, 4=opt1, 5=opt2)
//   Slots 6..8: Missile (6=ship, 7=opt1, 8=opt2)
// Laser replaces all existing primary shots for that shooter and sets s_type = SHOT_LASER.
// Returns true if a primary shot was fired.

var oidx, ox, oy, m_only, sa, sb, sm, s, fired;
oidx = argument0;
ox = argument1;
oy = argument2;
m_only = argument3;
fired = false;

sa = oidx;
sb = oidx + 3;
sm = oidx + 6;

// 1. Primary weapon (unless missile-only)
if (!m_only)
{
    if (global.weapon == global.WPN_LASER)
    {
        // Laser occupies slot sa (cancels any active laser/shot in sa & sb, PRG $A134)
        if (!instance_exists(global.pshot_slot[sa]))
        {
            s = instance_create(ox + 8, oy, obj_player_shot);
            global.pshot_slot[sa] = s;
            s.slot = sa;
            s.s_type = global.SHOT_LASER;
            s.vx = 12.0;
            s.vy = 0;
            s.depth = -2;
            fired = true;
        }
    }
    else if (global.weapon == global.WPN_DOUBLE)
    {
        // Double: straight shot in sa, 45-deg up-right shot in sb
        if (!instance_exists(global.pshot_slot[sa]))
        {
            s = instance_create(ox + 8, oy, obj_player_shot);
            global.pshot_slot[sa] = s;
            s.slot = sa;
            s.s_type = global.SHOT_NORMAL;
            s.vx = 7.0;
            s.vy = 0;
            s.depth = -2;
            fired = true;
        }
        if (!instance_exists(global.pshot_slot[sb]))
        {
            s = instance_create(ox, oy, obj_player_shot);
            global.pshot_slot[sb] = s;
            s.slot = sb;
            s.s_type = global.SHOT_DOUBLE;
            s.vx = 4.0;
            s.vy = -4.0;
            s.depth = -2;
            fired = true;
        }
    }
    else
    {
        // Normal: 2 active shots per emitter (sa and sb)
        if (!instance_exists(global.pshot_slot[sa]))
        {
            s = instance_create(ox + 8, oy, obj_player_shot);
            global.pshot_slot[sa] = s;
            s.slot = sa;
            s.s_type = global.SHOT_NORMAL;
            s.vx = 7.0;
            s.vy = 0;
            s.depth = -2;
            fired = true;
        }
        else if (!instance_exists(global.pshot_slot[sb]))
        {
            s = instance_create(ox + 8, oy, obj_player_shot);
            global.pshot_slot[sb] = s;
            s.slot = sb;
            s.s_type = global.SHOT_NORMAL;
            s.vx = 7.0;
            s.vy = 0;
            s.depth = -2;
            fired = true;
        }
    }
}

// 2. Missile (1 active per emitter, PRG $A156)
if (global.has_missile > 0 && !instance_exists(global.pshot_slot[sm]))
{
    s = instance_create(ox, oy + 6, obj_player_shot);
    global.pshot_slot[sm] = s;
    s.slot = sm;
    s.s_type = global.SHOT_MISSILE;
    s.vx = 0.5;
    s.vy = 2.0;
    s.on_ground = false;
    s.depth = -2;
}

return fired;
