/// obj_stage1_player - Step Event

var left;
var right;
var up;
var down;
var jump_pressed;
var attack_pressed;
var moved;

if (!active) {
    exit;
}

left = false;
right = false;
up = false;
down = false;
jump_pressed = false;
attack_pressed = false;

if (player_index == 1) {
    // NES D-pad + A/B semantics, mapped to keyboard keys for the test room.
    left = keyboard_check(vk_left);
    right = keyboard_check(vk_right);
    up = keyboard_check(vk_up);
    down = keyboard_check(vk_down);
    jump_pressed = keyboard_check_pressed(ord("Z"));
    attack_pressed = keyboard_check_pressed(ord("X"));
} else {
    left = keyboard_check(ord("A"));
    right = keyboard_check(ord("D"));
    up = keyboard_check(ord("W"));
    down = keyboard_check(ord("S"));
    jump_pressed = keyboard_check_pressed(ord("Q"));
    attack_pressed = keyboard_check_pressed(ord("E"));
}

// Attacks are a short, non-jumping action. The extracted poses occupy the
// same 18-frame window as the controlled ROM capture.
if (action == 2) {
    attack_timer += 1;
    if (attack_timer >= 18) {
        action = 0;
        attack_timer = 0;
        walk_timer = 0;
    }
    exit;
}

// Start the jump and apply its first integration step in this same frame.
// The resulting arc uses the measured initial velocity/gravity and floor()
// quantization; landing is clamped to the depth lane where the jump began.
if (action == 0 && jump_pressed) {
    action = 1;
    jump_timer = 0;
    ground_y = y;
    jump_y = y;
    jump_velocity = jump_initial_velocity;
}

if (action == 1) {
    jump_timer += 1;
    jump_y += jump_velocity;
    jump_velocity += jump_gravity;
    y = floor(jump_y);

    // Horizontal steering remains available during the jump; up/down depth
    // movement is a ground-plane action and is ignored while airborne.
    if (left) {
        x -= move_speed;
        facing = -1;
    } else if (right) {
        x += move_speed;
        facing = 1;
    }
    if (x < global.stage1_x_min) x = global.stage1_x_min;
    if (x > global.stage1_x_max) x = global.stage1_x_max;

    if (y >= ground_y || jump_timer >= 60) {
        y = ground_y;
        jump_y = ground_y;
        jump_velocity = 0;
        action = 0;
        jump_timer = 0;
        walk_timer = 0;
    }
    exit;
}

if (action == 0 && attack_pressed) {
    action = 2;
    attack_timer = 0;
    walk_timer = 0;
    exit;
}

// Ground-plane movement: left/right changes x, while up/down changes the
// depth anchor y. This is not a second jump control.
moved = false;
if (left) {
    x -= move_speed;
    facing = -1;
    moved = true;
} else if (right) {
    x += move_speed;
    facing = 1;
    moved = true;
}
if (up) {
    y -= depth_speed;
    moved = true;
} else if (down) {
    y += depth_speed;
    moved = true;
}

if (x < global.stage1_x_min) x = global.stage1_x_min;
if (x > global.stage1_x_max) x = global.stage1_x_max;
if (y < global.stage1_depth_min) y = global.stage1_depth_min;
if (y > global.stage1_depth_max) y = global.stage1_depth_max;
ground_y = y;

if (moved) {
    walk_timer += 1;
} else {
    walk_timer = 0;
}
animation_timer += 1;
