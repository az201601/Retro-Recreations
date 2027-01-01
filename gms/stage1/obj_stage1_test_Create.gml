/// obj_stage1_test - Create Event
/// First 256x240 Scene 1 gameplay screen. This is a standalone test room;
/// it does not change rm_stage_intro or any later screen.

room_speed = 60;
texture_set_interpolation(false);
draw_set_color(c_white);
draw_set_alpha(1);
depth = 100;

global.stage1_screen_width = 256;
global.stage1_screen_height = 240;
global.stage1_fire_tick = 0;
global.player_count = 1;
global.p1_turtle = 0;
global.p2_turtle = 1;

// The extracted room uses a fixed first-screen camera. These are anchor
// bounds, not collision-box claims; scrolling is intentionally not part of
// this first-screen milestone.
global.stage1_x_min = 8;
global.stage1_x_max = 248;
global.stage1_depth_min = 144;
global.stage1_depth_max = 190;

p1 = noone;
p2 = noone;
enemy = noone;
with (obj_stage1_player) {
    instance_destroy();
}

// instance_create runs Create before returning. Set per-player values
// immediately afterward, before the first Step or Draw event.
p1 = instance_create(128, 176, obj_stage1_player);
with (p1) {
    player_index = 1;
    turtle_index = 0;
    active = true;
    facing = 1;
}

p2 = instance_create(128, 176, obj_stage1_player);
with (p2) {
    player_index = 2;
    turtle_index = 1;
    active = false;
    facing = -1;
}

// The enemy is created by the test controller, just like the players. Its
// Create event initializes the global target to noone, so assign P1 only
// after instance_create has finished. No manual room instances are required.
with (obj_stage1_enemy) {
    instance_destroy();
}
enemy = instance_create(176, 176, obj_stage1_enemy);
global.stage1_enemy_target = p1;
with (enemy) {
    active = true;
    facing = -1;
    ground_y = y;
}
