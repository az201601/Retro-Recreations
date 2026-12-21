// obj_gameplay_opening: Step. Movement is provisional, not ROM-exact.
if (opening_frame >= 2) {
    // Scratch values are instance variables, assigned each active Step before use.
    opening_go_left = keyboard_check(vk_left);
    opening_go_right = keyboard_check(vk_right);
    opening_jump_pressed = keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("Z"));
    if (gamepad_is_connected(0)) {
        opening_go_left = opening_go_left || gamepad_button_check(0, gp_padl);
        opening_go_right = opening_go_right || gamepad_button_check(0, gp_padr);
        opening_jump_pressed = opening_jump_pressed || gamepad_button_check_pressed(0, gp_face1);
    }
    opening_input_direction = 0;
    if (opening_go_left && !opening_go_right) opening_input_direction = -1;
    if (opening_go_right && !opening_go_left) opening_input_direction = 1;
    if (opening_input_direction != 0) {
        opening_facing = opening_input_direction;
        opening_speed = clamp(opening_speed + opening_input_direction * 0.125, -1.5625, 1.5625);
    } else {
        if (opening_speed > 0) opening_speed = max(0, opening_speed - 0.125);
        if (opening_speed < 0) opening_speed = min(0, opening_speed + 0.125);
    }
    // Stop at the documented end of this opening slice; do not simulate the
    // uncaptured rest of the stage. The original camera does not scroll back.
    opening_old_x = opening_world_x;
    opening_world_x = clamp(opening_world_x + opening_speed, opening_camera, 152);
    if (opening_world_x == opening_camera && opening_speed < 0) opening_speed = 0;
    if (opening_world_x == 152 && opening_speed > 0) opening_speed = 0;
    opening_camera = min(64, max(opening_camera, floor(opening_world_x - 88)));
    if (opening_world_x != opening_old_x) opening_moving_frame += 1;
    else opening_moving_frame = 0;

    if (opening_jump_frame >= 0) {
        opening_jump_frame += 1;
        if (opening_jump_frame >= 33) opening_jump_frame = -1;
    } else if (opening_jump_pressed) {
        opening_jump_frame = 0;
    }
}
