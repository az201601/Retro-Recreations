// obj_gameplay_opening: Step. Movement is provisional, not ROM-exact.
if (opening_frame >= 2) {
    var go_left, go_right, jump_pressed, direction, old_x;
    go_left = keyboard_check(vk_left);
    go_right = keyboard_check(vk_right);
    jump_pressed = keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("Z"));
    if (gamepad_is_connected(0)) {
        go_left = go_left || gamepad_button_check(0, gp_padl);
        go_right = go_right || gamepad_button_check(0, gp_padr);
        jump_pressed = jump_pressed || gamepad_button_check_pressed(0, gp_face1);
    }
    direction = 0;
    if (go_left && !go_right) direction = -1;
    if (go_right && !go_left) direction = 1;
    if (direction != 0) {
        opening_facing = direction;
        opening_speed = clamp(opening_speed + direction * 0.125, -1.5625, 1.5625);
    } else {
        if (opening_speed > 0) opening_speed = max(0, opening_speed - 0.125);
        if (opening_speed < 0) opening_speed = min(0, opening_speed + 0.125);
    }
    // Stop at the documented end of this opening slice; do not simulate the
    // uncaptured rest of the stage. The original camera does not scroll back.
    old_x = opening_world_x;
    opening_world_x = clamp(opening_world_x + opening_speed, opening_camera, 152);
    if (opening_world_x == opening_camera && opening_speed < 0) opening_speed = 0;
    if (opening_world_x == 152 && opening_speed > 0) opening_speed = 0;
    opening_camera = min(64, max(opening_camera, floor(opening_world_x - 88)));
    if (opening_world_x != old_x) opening_moving_frame += 1;
    else opening_moving_frame = 0;

    if (opening_jump_frame >= 0) {
        opening_jump_frame += 1;
        if (opening_jump_frame >= 33) opening_jump_frame = -1;
    } else if (jump_pressed) {
        opening_jump_frame = 0;
    }
}
