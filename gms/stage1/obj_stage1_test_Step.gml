/// obj_stage1_test - Step Event

// Test-only mode and selection controls. No gamepad input is used.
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
if (keyboard_check_pressed(vk_f3)) {
    global.p1_turtle = (global.p1_turtle + 1) mod 4;
    with (p1) {
        turtle_index = global.p1_turtle;
    }
}
if (keyboard_check_pressed(vk_f4)) {
    global.p2_turtle = (global.p2_turtle + 1) mod 4;
    with (p2) {
        turtle_index = global.p2_turtle;
    }
}

// Reset both players after a mode or selection change, and on F2.
if (keyboard_check_pressed(vk_f1) || keyboard_check_pressed(vk_f2) ||
    keyboard_check_pressed(vk_f3) || keyboard_check_pressed(vk_f4)) {
    with (obj_stage1_player) {
        if (player_index == 1) {
            x = 48;
        } else {
            x = 184;
        }
        y = 184;
        vx = 0;
        vy = 0;
        on_ground = true;
    }
}

// Standalone test-room exit; the intro room is not modified.
if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) {
    room_goto(rm_title);
}
