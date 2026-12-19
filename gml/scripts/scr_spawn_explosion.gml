/// scr_spawn_explosion(x, y, type)
// ROM explosions advance every 6 frames; type 0 Fan (3 frames), 1 enemy (4 frames).
var inst, et;
et = argument2;
inst = instance_create(argument0, argument1, obj_explosion);
inst.frame_idx = 0;
inst.step_timer = global.EXPLOSION_STEP;
if (et == 0)
{
    inst.spr = spr_exp_fan;
    inst.total_frames = 3;
}
else
{
    inst.spr = spr_exp_enemy;
    inst.total_frames = 4;
}
return inst;
