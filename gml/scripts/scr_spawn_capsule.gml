/// scr_spawn_capsule(x, y)
// Spawns a red or blue power-up capsule (PRG $B4BA-$B4DD).
// Every 16th capsule (global.capsule_counter reaches 15 -> resets to 0) is BLUE (screen clear).

var inst, is_blue;
is_blue = false;
global.capsule_counter += 1;
if (global.capsule_counter >= 16)
{
    global.capsule_counter = 0;
    is_blue = true;
}

inst = instance_create(argument0, argument1, obj_capsule);
inst.is_blue = is_blue;
inst.anim_timer = 7;
inst.frame_idx = 0;
inst.depth = -14;
return inst;
