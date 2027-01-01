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

// action: 0 = ground/idle/walk, 1 = jump, 2 = normal ground attack,
// 3 = A+B special, 4 = delayed jump kick, 5 = hurt, 6 = knockback.
action = 0;

// Combat prototype. The ROM object-0 HP is 0x3C and its damage accumulator
// adds the attack record's low-nibble damage. The hit window and knockback
// arc below are standalone approximations, not a claim of ROM-exact physics.
hp = 60;
max_hp = 60;
damage_accumulator = 0;
pending_damage = 0;
pending_damage_direction = 1;
hurt_timer = 0;
knockback_timer = 0;
knockback_duration = 46;
knockback_direction = 1;
knockback_velocity_x = 0;
knockback_velocity_y = 0;
knockback_gravity = 0.25;
knockback_landed = false;

animation_timer = 0;
walk_timer = 0;
jump_timer = 0;
attack_timer = 0;
special_timer = 0;
kick_timer = 0;
kick_direction = 1;

move_speed = 1;
depth_speed = 1;
jump_initial_velocity = -7;
jump_gravity = 0.25;

// The original combo is unreliable in its middle input window. Accept both
// button orders through ROM delay 12, but leave delay 13+ on the kick path.
// jump_timer includes the initial A frame; attack_timer excludes its first
// frame because the normal-attack branch increments it after this check.
special_jump_combo_limit = 12;
special_attack_combo_limit = 12;
special_initial_velocity = -3.25;
special_gravity = 0.25;
kick_initial_velocity = 0.25;
kick_speed = 3;

// Atlas layout: eleven 80x80 cells in one horizontal strip. The anchor is
// (40,64), matching assets/graphics/stage1_gameplay/manifest.json.
atlas_cell_width = 80;
atlas_cell_height = 80;
atlas_anchor_x = 40;
atlas_anchor_y = 64;

// Special and kick poses use a separate atlas so the original eleven-cell
// artwork and its anchor remain unchanged. The wider cells fit the extended
// sword in both directions.
moves_atlas_cell_width = 128;
moves_atlas_anchor_x = 64;
moves_atlas_anchor_y = 64;
