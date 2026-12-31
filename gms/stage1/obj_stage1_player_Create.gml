/// obj_stage1_player - Create Event

depth = 0;
player_index = 1;
turtle_index = 0;
active = true;
facing = 1;

// x/y are the ROM object anchor used by the extracted atlas, not a GMS
// collision rectangle. The visible Leonardo sprite is approximately 24x48.
x = 128;
y = 176;
ground_y = y;
jump_y = y;
jump_velocity = 0;

// action: 0 = ground/idle/walk, 1 = jump, 2 = attack.
action = 0;
animation_timer = 0;
walk_timer = 0;
jump_timer = 0;
attack_timer = 0;

move_speed = 1;
depth_speed = 1;
jump_initial_velocity = -7;
jump_gravity = 0.25;

// Atlas layout: eleven 80x80 cells in one horizontal strip. The anchor is
// (40,64), matching assets/graphics/stage1_gameplay/manifest.json.
atlas_cell_width = 80;
atlas_cell_height = 80;
atlas_anchor_x = 40;
atlas_anchor_y = 64;
