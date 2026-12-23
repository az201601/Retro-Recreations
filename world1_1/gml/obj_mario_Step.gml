/// obj_mario - Step event (GameMaker Studio 1.4.1760)
/// Arrow keys move; Space or Z jumps; Shift or X runs.

var direction, max_speed, accel, jump_pressed, jump_held;
var steps, i, move_x, edge_x, top_y, bottom_y, tile_a, tile_b;
var hit_x, hit_y, score_bonus;

if (dead != 0) {
    dead_timer += 1;
    vsp += 0.24;
    y += vsp;
    if (dead_timer >= 75) {
        if (global.w1_lives > 0) {
            dead = 0;
            dead_timer = 0;
            life_counted = 0;
            x = 40;
            y = 192;
            prev_y = y;
            player_h = 16;
            mario_power = 0;
            hsp = 0;
            vsp = 0;
            on_ground = false;
            invuln = 120;
        } else {
            global.w1_phase = 4;
        }
    }
    exit;
}

// The controller owns the short flag slide and automatic walk into the castle.
if (global.w1_phase != 0) {
    exit;
}

prev_y = y;
if (invuln > 0) {
    invuln -= 1;
}

// Horizontal acceleration and friction.
direction = 0;
if (keyboard_check(vk_left)) {
    direction -= 1;
}
if (keyboard_check(vk_right)) {
    direction += 1;
}
if (direction < 0) {
    facing = -1;
} else if (direction > 0) {
    facing = 1;
}

max_speed = 2.0;
accel = 0.18;
if (keyboard_check(vk_shift) || keyboard_check(ord("X"))) {
    max_speed = 3.0;
    accel = 0.24;
}
if (direction != 0) {
    hsp += direction * accel;
    walk_frame = (walk_frame + 1) mod 12;
} else {
    hsp *= 0.78;
    if (abs(hsp) < 0.08) {
        hsp = 0;
    }
}
if (hsp > max_speed) {
    hsp = max_speed;
}
if (hsp < -max_speed) {
    hsp = -max_speed;
}

// Jump input can be held for a slightly higher arc.
jump_pressed = keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("Z"));
jump_held = keyboard_check(vk_space) || keyboard_check(ord("Z"));
if (jump_pressed && on_ground) {
    vsp = -4.8;
    on_ground = false;
}
if (vsp < 0 && jump_held) {
    vsp += 0.16;
} else {
    vsp += 0.28;
}
if (vsp > 5) {
    vsp = 5;
}

// Horizontal collision in <=1px increments prevents tunnelling through pipes and blocks.
steps = ceil(abs(hsp));
if (steps < 1) {
    steps = 1;
}
move_x = hsp / steps;
for (i = 0; i < steps; i += 1) {
    if (move_x > 0) {
        edge_x = x + 14 + move_x;
    } else {
        edge_x = x + 2 + move_x;
    }
    if (scr_w1_solid_at(edge_x, y + 2) || scr_w1_solid_at(edge_x, y + player_h - 2)) {
        hsp = 0;
        break;
    }
    x += move_x;
}

// Vertical collision. Hitting the underside activates coin/power-up/brick blocks.
on_ground = false;
steps = ceil(abs(vsp));
if (steps < 1) {
    steps = 1;
}
move_x = vsp / steps;
for (i = 0; i < steps; i += 1) {
    if (move_x > 0) {
        bottom_y = y + player_h + move_x;
        tile_a = scr_w1_tile_at(x + 3, bottom_y);
        tile_b = scr_w1_tile_at(x + 12, bottom_y);
        if (tile_a > 0 || tile_b > 0) {
            y = floor(bottom_y / 16) * 16 - player_h;
            vsp = 0;
            on_ground = true;
            break;
        }
        y += move_x;
    } else if (move_x < 0) {
        top_y = y + move_x;
        tile_a = scr_w1_tile_at(x + 3, top_y);
        tile_b = scr_w1_tile_at(x + 12, top_y);
        if (tile_a > 0 || tile_b > 0) {
            if (tile_a > 0) {
                hit_x = x + 3;
                hit_y = top_y;
            } else {
                hit_x = x + 12;
                hit_y = top_y;
            }
            scr_w1_hit_block(hit_x, hit_y, id);
            y = floor(top_y / 16) * 16 + 16;
            vsp = 0.8;
            break;
        }
        y += move_x;
    }
}

// Falling into a pit or out of the course costs a life even after a mushroom.
if (y > 260) {
    scr_w1_hurt_player(id, 1);
}

// Touching the pole starts the slide and then the auto-walk to the castle.
if (dead == 0 && global.w1_phase == 0 && x + 14 >= global.w1_flag_x - 1 && x + 2 <= global.w1_flag_x + 2 && y + player_h > 48) {
    global.w1_phase = 1;
    global.w1_flag_y = 64;
    score_bonus = floor((208 - y) / 16) * 100;
    if (score_bonus < 100) {
        score_bonus = 100;
    }
    global.w1_score += score_bonus;
    hsp = 0;
    vsp = 0;
}
