/// scr_spawn_explosion(x, y, exp_type)
// Spawns an explosion effect matching PRG $B4A0-$B51F (6 frames per step, scrolls left at 0.5 px/f).
// exp_type: 0=fan (3f), 1=enemy (4f), 2=large/hatch (5f), 4=boss (6f).

var inst;
inst = instance_create(argument0, argument1, obj_explosion);
inst.exp_type = argument2;
switch (argument2)
{
    case 0:
        inst.spr = spr_exp_fan;
        inst.total_frames = 3;
        break;
    case 1:
        inst.spr = spr_exp_enemy;
        inst.total_frames = 4;
        break;
    case 2:
        inst.spr = spr_exp_large;
        inst.total_frames = 5;
        break;
    default:
        inst.spr = spr_exp_boss;
        inst.total_frames = 6;
        break;
}
inst.step_timer = 6;
inst.frame_idx = 0;
inst.depth = -20;
return inst;
