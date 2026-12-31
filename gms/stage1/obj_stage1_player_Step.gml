/// obj_stage1_player - Step Event

var direction;
var jump_pressed;
var old_y;
var old_bottom;
var new_bottom;
var platform_index;
var px;
var py;
var pw;
var landing_found;
var landing_y;
var landing_platform_y;

if (!active) {
    exit;
}

direction = 0;
jump_pressed = false;
if (player_index == 1) {
    if (keyboard_check(vk_left)) direction -= 1;
    if (keyboard_check(vk_right)) direction += 1;
    if (keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(ord("X"))) {
        jump_pressed = true;
    }
} else {
    if (keyboard_check(ord("A"))) direction -= 1;
    if (keyboard_check(ord("D"))) direction += 1;
    if (keyboard_check_pressed(ord("W")) || keyboard_check_pressed(ord("S"))) {
        jump_pressed = true;
    }
}

vx = direction * move_speed;
x += vx;
if (x < 0) x = 0;
if (x > room_width - player_width) x = room_width - player_width;

if (jump_pressed && on_ground) {
    vy = jump_speed;
    on_ground = false;
}
vy += gravity;
if (vy > max_fall_speed) vy = max_fall_speed;

old_y = y;
old_bottom = old_y + player_height;
y += vy;
new_bottom = y + player_height;
on_ground = false;

// Platforms are one-way: land only when falling from above. Choose the
// highest crossed surface so a fast fall cannot skip a platform or the ground.
landing_found = false;
landing_y = y;
landing_platform_y = 100000;
for (platform_index = 0; platform_index < 4; platform_index += 1) {
    if (platform_index == 0) {
        px = 0;
        py = global.stage_ground_y;
        pw = room_width;
    } else if (platform_index == 1) {
        px = global.stage_platform_1_x;
        py = global.stage_platform_1_y;
        pw = global.stage_platform_1_w;
    } else if (platform_index == 2) {
        px = global.stage_platform_2_x;
        py = global.stage_platform_2_y;
        pw = global.stage_platform_2_w;
    } else {
        px = global.stage_platform_3_x;
        py = global.stage_platform_3_y;
        pw = global.stage_platform_3_w;
    }

    if (vy >= 0 && old_bottom <= py && new_bottom >= py &&
        x + player_width > px && x < px + pw) {
        if (!landing_found || py < landing_platform_y) {
            landing_found = true;
            landing_platform_y = py;
            landing_y = py - player_height;
        }
    }
}

if (landing_found) {
    y = landing_y;
    vy = 0;
    on_ground = true;
} else if ((new_bottom >= global.stage_ground_y &&
            old_bottom >= global.stage_ground_y) ||
           new_bottom > room_height) {
    // Recover to the ground rather than leaving the player inside its fill.
    y = global.stage_ground_y - player_height;
    vy = 0;
    on_ground = true;
}
