/// obj_stage_intro - Step Event

// Do not advance before the first displayed frame. This keeps city frame 0
// visible on room entry whether GMS runs Create, Step, then Draw, or Draw first.
if (!intro_complete) {
    if (intro_first_step) {
        intro_first_step = false;
    } else {
        intro_timer += 1;
        if (intro_timer >= 819) {
            intro_complete = true;
        }
    }
}

// Gameplay is the next milestone. At intro frame 819 the ROM reaches gameplay;
// until that room exists, remain on the measured black frame rather than
// inventing a transition to the title.
if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) {
    room_goto(rm_title);
}
