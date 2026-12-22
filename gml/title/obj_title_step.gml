// obj_title: Step event. Replace the input handling with your project's
// controller system if you have one. Requires room_speed = 60.
title_frame += 1;
if (title_frame > 60 * 60 * 8) title_frame = 1;   // wrap; no attract sequence built yet

if (keyboard_check_pressed(vk_enter) || gamepad_button_check_pressed(0, gp_start)) {
    title_start = true;
    event_user(0);   // connect this to your new-game / level-start flow
}
if (keyboard_check_pressed(vk_shift) || gamepad_button_check_pressed(0, gp_select)) {
    title_frame = 0; // reset idle timer (attract placeholder)
}
