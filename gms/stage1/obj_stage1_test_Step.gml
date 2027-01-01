/// obj_stage1_test - Step Event

// The three captured fire plates each last eight NES frames. The HUD and
// room pixels are identical in all three plates.
global.stage1_fire_tick += 1;
if (global.stage1_fire_tick >= 24) {
    global.stage1_fire_tick = 0;
}

// F1 toggles the standalone 1P/2P test mode; F2 resets the players and enemy;
// F3 toggles the prototype enemy. Selection keys from the old portrait
// prototype are intentionally not present.
if (keyboard_check_pressed(vk_f1)) {
    if (global.player_count == 2) {
        global.player_count = 1;
    } else {
        global.player_count = 2;
    }
    with (p2) {
        active = (global.player_count == 2);
    }
}

if (keyboard_check_pressed(vk_f1) || keyboard_check_pressed(vk_f2)) {
    with (obj_stage1_player) {
        x = 128;
        y = 176;
        ground_y = 176;
        jump_y = 176;
        jump_velocity = 0;
        action = 0;
        jump_timer = 0;
        attack_timer = 0;
        special_timer = 0;
        kick_timer = 0;
        kick_direction = 1;
        walk_timer = 0;
        animation_timer = 0;
        hp = max_hp;
        damage_accumulator = 0;
        pending_damage = 0;
        pending_damage_direction = 1;
        hurt_timer = 0;
        knockback_timer = 0;
        knockback_velocity_x = 0;
        knockback_velocity_y = 0;
        knockback_landed = false;
        if (player_index == 1) {
            facing = 1;
        } else {
            facing = -1;
        }
    }
    global.stage1_fire_tick = 0;
}

// F2 restores the enemy anchor, HP, and state machine as well as the players.
if (keyboard_check_pressed(vk_f2)) {
    global.stage1_enemy_target = p1;
    with (obj_stage1_enemy) {
        x = 176;
        y = 176;
        ground_y = 176;
        jump_y = 176;
        jump_velocity = 0;
        hp = 4;
        state = 0;
        state_timer = 0;
        walk_timer = 0;
        attack_cooldown = 0;
        player_attack_consumed = false;
        enemy_attack_consumed = false;
        hurt_direction = 1;
        facing = -1;
        active = true;
    }
}

// F3 is a standalone-test convenience, not a ROM control. F2 restores a
// removed enemy after its death sequence.
if (keyboard_check_pressed(vk_f3) && instance_exists(enemy)) {
    enemy.active = !enemy.active;
}

// Standalone test-room exit; the intro room is not modified.
if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) {
    room_goto(rm_title);
}
