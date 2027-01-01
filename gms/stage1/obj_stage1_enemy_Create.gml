/// obj_stage1_enemy - Create Event

depth = 0;
active = true;
facing = -1;

// GMS 1.4 has no global-variable existence function. The test controller
// assigns P1 immediately after creating the enemy; noone is the standalone
// default and is safe for instance_exists() in the Step event.
global.stage1_enemy_target = noone;

// x/y are the ROM object anchor, not a collision rectangle. The test room
// places the instance at (176,176); these defaults make the object usable on
// its own as well.
x = 176;
y = 176;
ground_y = y;
jump_y = y;
jump_velocity = 0;

// action/state: 0 = ground, 1 = jump, 2 = attack, 3 = hurt, 4 = death,
// 5 = removed. The original soldier has four HP.
hp = 4;
max_hp = 4;
state = 0;
state_timer = 0;
walk_timer = 0;
attack_cooldown = 0;
player_attack_consumed = false;
enemy_attack_consumed = false;
hurt_direction = 1;

move_speed = 1;
depth_speed = 1;
jump_initial_velocity = -7;
jump_gravity = 0.25;

// Twelve 80x80 cells in each directional atlas. The anchor is measured from
// the ROM object position; see enemy_manifest.json.
atlas_cell_width = 80;
atlas_cell_height = 80;
atlas_anchor_x = 40;
atlas_anchor_y = 63;
walk_phase_length = 11;
