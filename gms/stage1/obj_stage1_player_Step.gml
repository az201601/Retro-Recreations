/// obj_stage1_player - Step Event

var left;
var right;
var up;
var down;
var jump_pressed;
var attack_pressed;
var jump_held;
var attack_held;
var moved;
var damage_amount;
var damage_direction;

if (!active) {
    exit;
}

// The enemy prototype queues damage here so either player instance can be
// hit without depending on object execution order. The ROM adds this damage
// to $91; six accumulated damage points select its knockback response.
if (pending_damage > 0) {
    damage_amount = pending_damage;
    damage_direction = pending_damage_direction;
    pending_damage = 0;
    hp = max(0, hp - damage_amount);
    damage_accumulator += damage_amount;
    hurt_timer = 0;
    knockback_timer = 0;
    action = 5;
    jump_timer = 0;
    attack_timer = 0;
    special_timer = 0;
    kick_timer = 0;
    walk_timer = 0;
    jump_velocity = 0;
    if (damage_accumulator >= 6) {
        damage_accumulator = 0;
        action = 6;
        knockback_direction = damage_direction;
        knockback_velocity_x = knockback_direction * 3;
        knockback_velocity_y = -3;
        knockback_landed = false;
        ground_y = y;
        jump_y = y;
    }
}

// Ordinary hits are a short hurt pose with no forced movement in this
// prototype. The ROM's normal-hit position trace is unchanged for the sampled
// event; its complete recovery/collision rules remain unimplemented.
if (action == 5) {
    hurt_timer += 1;
    if (hurt_timer >= 8) {
        action = 0;
        hurt_timer = 0;
        ground_y = y;
        jump_y = y;
    }
    exit;
}

// Knockback is deliberately a simple arc for the standalone test room. The
// ROM capture shows fixed-point signed offsets and collision-dependent
// reversal; those rules are not yet reproduced here.
if (action == 6) {
    knockback_timer += 1;
    x += knockback_velocity_x;
    if (!knockback_landed) {
        y += knockback_velocity_y;
        knockback_velocity_y += knockback_gravity;
        if (y >= ground_y || y <= global.stage1_depth_min) {
            y = (y >= ground_y ? ground_y : global.stage1_depth_min);
            knockback_velocity_y = 0;
            knockback_landed = true;
        }
    }
    if (x < global.stage1_x_min) x = global.stage1_x_min;
    if (x > global.stage1_x_max) x = global.stage1_x_max;
    if (y < global.stage1_depth_min) y = global.stage1_depth_min;
    if (y > global.stage1_depth_max) y = global.stage1_depth_max;
    if (knockback_timer >= knockback_duration) {
        action = 0;
        knockback_timer = 0;
        knockback_velocity_x = 0;
        knockback_velocity_y = 0;
        knockback_landed = false;
        ground_y = y;
        jump_y = y;
        jump_velocity = 0;
        walk_timer = 0;
    }
    exit;
}

left = false;
right = false;
up = false;
down = false;
jump_pressed = false;
attack_pressed = false;
jump_held = false;
attack_held = false;

if (player_index == 1) {
    // NES D-pad + A/B semantics, mapped to keyboard keys for the test room.
    left = keyboard_check(vk_left);
    right = keyboard_check(vk_right);
    up = keyboard_check(vk_up);
    down = keyboard_check(vk_down);
    jump_held = keyboard_check(ord("Z"));
    attack_held = keyboard_check(ord("X"));
    jump_pressed = keyboard_check_pressed(ord("Z"));
    attack_pressed = keyboard_check_pressed(ord("X"));
} else {
    left = keyboard_check(ord("A"));
    right = keyboard_check(ord("D"));
    up = keyboard_check(ord("W"));
    down = keyboard_check(ord("S"));
    jump_held = keyboard_check(ord("Q"));
    attack_held = keyboard_check(ord("E"));
    jump_pressed = keyboard_check_pressed(ord("Q"));
    attack_pressed = keyboard_check_pressed(ord("E"));
}

// Special: the original A+B move. Both button orders are accepted during the
// combo window so a near-simultaneous press does not depend on frame order.
if (action == 3) {
    special_timer += 1;
    jump_y += jump_velocity;
    jump_velocity += special_gravity;
    y = floor(jump_y);

    if (y >= ground_y || special_timer >= 60) {
        y = ground_y;
        jump_y = ground_y;
        jump_velocity = 0;
        action = 0;
        jump_timer = 0;
        special_timer = 0;
        kick_timer = 0;
        walk_timer = 0;
    }
    exit;
}

// Delayed jump kick: jump + attack, with an optional direction selecting the
// horizontal direction. B without a direction retains the original ROM path.
if (action == 4) {
    kick_timer += 1;
    jump_y += jump_velocity;
    jump_velocity += jump_gravity;
    y = floor(jump_y);
    x += kick_direction * kick_speed;
    if (x < global.stage1_x_min) x = global.stage1_x_min;
    if (x > global.stage1_x_max) x = global.stage1_x_max;

    if (y >= ground_y || kick_timer >= 60) {
        y = ground_y;
        jump_y = ground_y;
        jump_velocity = 0;
        action = 0;
        jump_timer = 0;
        special_timer = 0;
        kick_timer = 0;
        walk_timer = 0;
    }
    exit;
}

// B followed quickly by A is the same special combo, not a normal attack.
if (action == 2 && jump_pressed && attack_timer < special_attack_combo_limit) {
    action = 3;
    jump_timer = 0;
    special_timer = 0;
    kick_timer = 0;
    ground_y = y;
    jump_y = y + jump_initial_velocity;
    y = floor(jump_y);
    jump_velocity = special_initial_velocity;
    walk_timer = 0;
    exit;
}

// Attacks are a short, non-jumping action. The extracted poses occupy the
// same 18-frame window as the controlled ROM capture.
if (action == 2) {
    attack_timer += 1;
    if (attack_timer >= 18) {
        action = 0;
        attack_timer = 0;
        special_timer = 0;
        kick_timer = 0;
        walk_timer = 0;
    }
    exit;
}

// Simultaneous ground A+B has priority over both ordinary jump and normal
// attack. This is the reliable special input, rather than a ground A+B normal
// attack substitution.
if (action == 0 && ((jump_pressed && attack_pressed) ||
                    (jump_held && attack_held && (jump_pressed || attack_pressed)))) {
    action = 3;
    special_timer = 0;
    kick_timer = 0;
    jump_timer = 0;
    ground_y = y;
    jump_y = y + jump_initial_velocity;
    y = floor(jump_y);
    jump_velocity = special_initial_velocity;
    walk_timer = 0;
    exit;
}

// Start the jump and apply its first integration step in this same frame.
// The resulting arc uses the measured initial velocity/gravity and floor()
// quantization; landing is clamped to the depth lane where the jump began.
if (action == 0 && jump_pressed) {
    action = 1;
    jump_timer = 0;
    special_timer = 0;
    kick_timer = 0;
    ground_y = y;
    jump_y = y;
    jump_velocity = jump_initial_velocity;
}

if (action == 1) {
    // At this point jump_timer is the ROM delay of the current B press:
    // delays 1-12 select the special; delay 13 and later select the kick.
    if (attack_pressed) {
        if (jump_timer <= special_jump_combo_limit) {
            action = 3;
            special_timer = 0;
            kick_timer = 0;
            jump_velocity = special_initial_velocity;
            walk_timer = 0;
            exit;
        } else {
            if (left) {
                kick_direction = -1;
            } else if (right) {
                kick_direction = 1;
            } else {
                kick_direction = facing;
            }
            facing = kick_direction;
            action = 4;
            kick_timer = 0;
            special_timer = 0;
            jump_y = y;
            jump_velocity = kick_initial_velocity;
            x += kick_direction * kick_speed;
            if (x < global.stage1_x_min) x = global.stage1_x_min;
            if (x > global.stage1_x_max) x = global.stage1_x_max;
            walk_timer = 0;
            exit;
        }
    }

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
        special_timer = 0;
        kick_timer = 0;
        walk_timer = 0;
    }
    exit;
}

if (action == 0 && attack_pressed) {
    action = 2;
    attack_timer = 0;
    special_timer = 0;
    kick_timer = 0;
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
