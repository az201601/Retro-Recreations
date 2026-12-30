/// obj_title - Step Event
/// No copyright screen, no attract/demo mode: the title stays up until input.

var old_index = menu_index;

// The ROM keeps the title up for 130 frames after START, shows a black
// screen for 9 frames, then enters character select on frame 139.
if (confirm_timer >= 0) {
    confirm_timer += 1;
    if (confirm_timer >= 139) {
        room_goto(rm_char_select);
    }
    exit;
}

// Move the turtle-head cursor between the two options
if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
    menu_index = 0;
}
if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
    menu_index = 1;
}

// Cursor movement sound (extracted from the NES title screen with FCEUX)
if (menu_index != old_index) {
    sound_play(snd_menu_move);
}

// NES START / A (Z / X / Space / Enter) confirms and advances
if (keyboard_check_pressed(ord("Z")) ||
    keyboard_check_pressed(ord("X")) ||
    keyboard_check_pressed(vk_space) ||
    keyboard_check_pressed(vk_return)) {
    sound_play(snd_menu_confirm);
    global.player_count = menu_index + 1;
    confirm_timer = 0;
}
