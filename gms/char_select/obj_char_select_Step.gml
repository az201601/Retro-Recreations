/// obj_char_select - Step Event
/// D-pad moves the highlight in the 2x2 grid (wraps on both axes).
/// A (Z / X / Space / Enter) locks the turtle. In 2P mode P1 locks
/// first, then P2 moves and locks. Esc / Backspace returns to title.

blink_timer += 1;

// Confirm transition in progress: count elapsed NES frames, then leave.
// The first A press is frame 0; the intro cutscene starts on frame 139.
if (confirm_timer >= 0) {
    confirm_timer += 1;
    if (confirm_timer >= 139) {
        sound_stop(bgm_char_select);
        room_goto(rm_stage_intro);
    }
    exit;
}

// Which selection is active?
var active_is_p1 = true;
if (global.player_count == 2 && p1_locked && !p2_locked) {
    active_is_p1 = false;
}
var cur;
if (active_is_p1) {
    cur = sel1;
} else {
    cur = sel2;
}
var old = cur;

// D-pad movement with wrap (2 columns x 2 rows)
var col = cur mod 2;
var row = cur div 2;
if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
    col = (col + 1) mod 2;
}
if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
    col = (col + 1) mod 2;
}
if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
    row = (row + 1) mod 2;
}
if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
    row = (row + 1) mod 2;
}
cur = row * 2 + col;

if (cur != old) {
    sound_play(snd_char_move);
}
if (active_is_p1) {
    sel1 = cur;
} else {
    sel2 = cur;
}

// Confirm (NES A button)
if (keyboard_check_pressed(ord("Z")) ||
    keyboard_check_pressed(ord("X")) ||
    keyboard_check_pressed(vk_space) ||
    keyboard_check_pressed(vk_return)) {
    sound_play(snd_char_confirm);
    if (global.player_count == 1) {
        global.p1_turtle = sel1;
        confirm_timer = 0;
    } else if (!p1_locked) {
        p1_locked = true;
        global.p1_turtle = sel1;
    } else if (!p2_locked) {
        p2_locked = true;
        global.p2_turtle = sel2;
        confirm_timer = 0;
    }
}

// Back to title (for testing)
if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) {
    sound_stop(bgm_char_select);
    room_goto(rm_title);
}
