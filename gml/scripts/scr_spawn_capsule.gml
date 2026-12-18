/// scr_spawn_capsule(x, y)
// Spawns a red or blue power-up capsule (PRG $AEC1-$AED6).
// Every 16th capsule (global.capsule_counter increments 15 -> 16 -> wraps to 0) is BLUE.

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
inst.anim_timer = 6;
inst.frame_idx = 0;
inst.depth = -14;
return inst;
