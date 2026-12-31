/// obj_stage1_test - Create Event
/// Standalone Scene 1 movement prototype. This does not change rm_stage_intro.

room_speed = 60;
texture_set_interpolation(false);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
depth = 100;

// This standalone room owns its test setup. Assign every global before any
// player Step or Draw event reads it; no variable-inspection APIs are needed.
global.player_count = 1;
global.p1_turtle = 0;
global.p2_turtle = 1;

// Basic single-screen layout, shared with the player collision code.
global.stage_ground_y = 208;
global.stage_platform_1_x = 24;
global.stage_platform_1_y = 152;
global.stage_platform_1_w = 80;
global.stage_platform_2_x = 152;
global.stage_platform_2_y = 152;
global.stage_platform_2_w = 80;
global.stage_platform_3_x = 88;
global.stage_platform_3_y = 96;
global.stage_platform_3_w = 80;

// The controller creates both players; do not place player instances manually.
p1 = noone;
p2 = noone;
with (obj_stage1_player) {
    instance_destroy();
}

// instance_create runs the player Create event before returning. Set the
// per-player values immediately afterward, before the first Step or Draw.
p1 = instance_create(48, 184, obj_stage1_player);
with (p1) {
    player_index = 1;
    turtle_index = global.p1_turtle;
    active = true;
}

p2 = instance_create(184, 184, obj_stage1_player);
with (p2) {
    player_index = 2;
    turtle_index = global.p2_turtle;
    active = (global.player_count == 2);
}
