/// obj_mario - Create event (GameMaker Studio 1.4.1760)
/// A sprite-less object: the Draw event reuses the title package's 16x16 Mario sprite.

image_speed = 0;
depth = -100;
player_h = 16;
mario_power = 0;
hsp = 0;
vsp = 0;
facing = 1;
on_ground = false;
prev_y = y;
invuln = 0;
dead = 0;
dead_timer = 0;
life_counted = 0;
walk_frame = 0;
