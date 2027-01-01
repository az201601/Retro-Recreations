/// obj_stage1_enemy - Step Event

var target;
var target_exists;
var dx;
var dy;
var moving;

if (!active || state == 5) {
    exit;
}

target = global.stage1_enemy_target;
target_exists = instance_exists(target);

// The prototype enemy's attack deals one queued damage point in a nine-to-
// twelve-frame window. This is a test-room hit window, not a ROM collision
// claim. The player applies it on its next Step, avoiding execution-order
// dependence between the two objects.
if (state == 2 && target_exists && target.active) {
    if (state_timer == 0) {
        enemy_attack_consumed = false;
    }
    if (!enemy_attack_consumed && state_timer >= 9 && state_timer <= 12) {
        dx = target.x - x;
        dy = target.y - y;
        if (abs(dx) <= 32 && abs(dy) <= 12 &&
            ((facing < 0 && dx <= 8) || (facing > 0 && dx >= -8))) {
            target.pending_damage += 1;
            if (dx > 0) {
                target.pending_damage_direction = 1;
            } else if (dx < 0) {
                target.pending_damage_direction = -1;
            } else {
                target.pending_damage_direction = -facing;
            }
            enemy_attack_consumed = true;
        }
    }
} else if (state != 2) {
    enemy_attack_consumed = false;
}

// A player attack can hit once per attack. This is deliberately a small
// standalone-test hit check, not a claim of complete ROM combat/collision
// behavior. The four-to-ten frame window is a small standalone-test choice,
// not a claim of ROM-exact combat timing.
if (state != 3 && state != 4 && target_exists) {
    if (target.action != 2 || target.attack_timer == 0) {
        player_attack_consumed = false;
    }
    if (!player_attack_consumed && target.action == 2 &&
        target.attack_timer >= 4 && target.attack_timer <= 10) {
        dx = x - target.x;
        dy = y - target.y;
        if (abs(dx) <= 32 && abs(dy) <= 12 &&
            ((target.facing < 0 && dx <= 8) ||
             (target.facing > 0 && dx >= -8))) {
            hp -= 1;
            player_attack_consumed = true;
            hurt_direction = 1;
            if (dx >= 0) {
                hurt_direction = -1;
            }
            state_timer = 0;
            if (hp <= 0) {
                state = 4;
            } else {
                state = 3;
            }
            exit;
        }
    }
} else {
    player_attack_consumed = false;
}

if (state == 3) {
    // Hurt lasts 22 frames in the source trace. A short knockback is enough
    // for the standalone test and does not alter the player object.
    state_timer += 1;
    if (state_timer <= 8) {
        x += hurt_direction;
    }
    if (x < 8) x = 8;
    if (x > 248) x = 248;
    if (state_timer >= 22) {
        state = 0;
        state_timer = 0;
        walk_timer = 0;
    }
    exit;
}

if (state == 4) {
    // Death records: static body cell for 58 frames, then three six-frame
    // explosion stages. The final frame is followed by removal, as in the
    // ROM trace; the falling motion itself is not fully reproduced.
    state_timer += 1;
    if (state_timer <= 8) {
        x += hurt_direction;
    }
    if (x < 8) x = 8;
    if (x > 248) x = 248;
    if (state_timer >= 76) {
        state = 5;
        active = false;
    }
    exit;
}

if (state == 2) {
    // attack_0 holds for nine frames and attack_1 for ten.
    state_timer += 1;
    if (state_timer >= 19) {
        state = 0;
        state_timer = 0;
        attack_cooldown = 60;
    }
    exit;
}

if (state == 1) {
    state_timer += 1;
    jump_y += jump_velocity;
    jump_velocity += jump_gravity;
    y = floor(jump_y);
    if (y >= ground_y || state_timer >= 60) {
        y = ground_y;
        jump_y = ground_y;
        jump_velocity = 0;
        state = 0;
        state_timer = 0;
        walk_timer = 0;
    }
    exit;
}

// Ground-plane prototype AI. It approaches the first player, plays an attack
// pose when close, and occasionally jumps when the depth difference is large.
// Its attack queues one damage point through the prototype hit check above.
if (attack_cooldown > 0) {
    attack_cooldown -= 1;
}
moving = false;
if (target_exists) {
    dx = target.x - x;
    dy = target.y - y;

    if (abs(dx) <= 24 && abs(dy) <= 8 && attack_cooldown == 0) {
        state = 2;
        state_timer = 0;
        if (dx < 0) {
            facing = -1;
        } else {
            facing = 1;
        }
        exit;
    }

    if (abs(dy) > 16 && attack_cooldown == 0) {
        state = 1;
        state_timer = 0;
        ground_y = y;
        jump_y = y;
        jump_velocity = jump_initial_velocity;
        attack_cooldown = 90;
        exit;
    }

    if (abs(dx) > 16) {
        if (dx < 0) {
            x -= move_speed;
            facing = -1;
        } else {
            x += move_speed;
            facing = 1;
        }
        moving = true;
    }
    if (abs(dy) > 4) {
        if (dy < 0) {
            y -= depth_speed;
        } else {
            y += depth_speed;
        }
        moving = true;
    }
}

if (moving) {
    walk_timer += 1;
} else {
    walk_timer = 0;
}

if (x < 8) x = 8;
if (x > 248) x = 248;
if (y < 144) y = 144;
if (y > 190) y = 190;
ground_y = y;
