/// scr_spawn_enemy(type, x, y, is_red)
// Allocates one ROM-style air enemy from the 10-slot pool.
var i, inst, et, sx, sy, red;
et = argument0;
sx = argument1;
sy = argument2;
red = argument3;
for (i = 0; i < global.ENEMY_POOL; i += 1)
{
    if (!instance_exists(global.enemy_slot[i]))
    {
        inst = instance_create(sx, sy, obj_enemy);
        inst.slot = i;
        inst.type = et;
        inst.is_red = red;
        inst.x = sx;
        inst.y = sy;
        inst.depth = -12;
        if (et == global.ET_GARUN)
        {
            inst.vx = -2; inst.vy = 2; inst.grav = 0.125;
        }
        else if (et == global.ET_FAN)
        {
            inst.vx = -2; inst.vy = 0;
            if (sy < 112) inst.turn_dir = 1; else inst.turn_dir = -1;
        }
        else if (et == global.ET_JUMPER)
        {
            inst.vx = -2; inst.vy = -3; inst.grav = 0.125; inst.depth = 0;
        }
        else if (et == global.ET_RUGAL)
        {
            inst.vx = -1; inst.vy = 0; inst.depth = -12;
        }
        global.enemy_slot[i] = inst;
        return inst;
    }
}
return noone;
