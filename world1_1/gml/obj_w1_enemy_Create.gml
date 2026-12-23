/// obj_w1_enemy - Create event
/// kind 0 = Goomba, kind 1 = Koopa; obj_world1 sets kind immediately after instance_create.

image_speed = 0;
depth = 0;
kind = 0;
state = 0;          // 0 walking, 1 flattened, 2 Koopa shell
hsp = -0.72;
vsp = 0;
enemy_h = 16;
dead_timer = 0;
walk_frame = 0;
