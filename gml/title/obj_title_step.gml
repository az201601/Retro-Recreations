// obj_title: Step event.
// Enter / controller Start = start; Shift / controller Select = select.
// Only Start and Select affect this title screen in the tested ROM.
title_frame += 1;

if (title_phase == 0) {
    // The NES displays the result of input on the next rendered frame.
    var do_start, do_select;
    do_start = title_queued_start;
    do_select = title_queued_select;
    title_queued_start = false;
    title_queued_select = false;

    if (!title_arrived) {
        title_x = max(0, 265 - title_frame);
        if (title_x == 0) {
            title_arrived = true;
            title_arrival_frame = title_frame;
            title_idle = 0;
        }
    }

    if (do_start || do_select) {
        if (!title_arrived) {
            // Start or Select skips the remaining scroll; it does not start
            // the game until Start is released and pressed again.
            title_arrived = true;
            title_arrival_frame = title_frame;
            title_x = 0;
            title_idle = 0;
        } else if (do_start) {
            title_phase = 1;
            title_destination = 0;
            title_transition_frame = title_frame;
            audio_stop_sound(title_music);
        } else {
            // Select has no visible menu, but resets the attract timer.
            title_idle = 0;
        }
    } else if (title_arrived && title_frame > title_arrival_frame) {
        title_idle += 1;
        if (title_idle >= 2048) {
            title_phase = 1;
            title_destination = 1;
            title_transition_frame = title_frame;
            audio_stop_sound(title_music);
        }
    }

    if (title_phase == 0 && title_frame >= 8) {
        title_queued_start = keyboard_check_pressed(vk_enter);
        title_queued_select = keyboard_check_pressed(vk_shift);
        if (gamepad_is_connected(0)) {
            title_queued_start = title_queued_start || gamepad_button_check_pressed(0, gp_start);
            title_queued_select = title_queued_select || gamepad_button_check_pressed(0, gp_select);
        }
    }
} else if (title_phase == 1) {
    if (title_frame - title_transition_frame >= 2) {
        // Stay black if the corresponding user event has not been connected.
        title_phase = 2;
        if (title_destination == 0) {
            event_user(0); // area/round introduction, then opening gameplay slice
        } else {
            event_user(1); // TODO: attract/demo playback
        }
    }
}
