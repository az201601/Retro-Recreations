/// scr_w1_spawn_enemy(x, y, kind)
/// kind 0 = Goomba, kind 1 = Koopa.

var e;
e = instance_create(argument0, argument1, obj_w1_enemy);
e.kind = argument2;
