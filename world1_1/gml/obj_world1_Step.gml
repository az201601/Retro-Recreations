/// obj_world1 - Step event (GameMaker Studio 1.4.1760)

var p, target_y;
p = instance_find(obj_mario, 0);
if (p == noone) {
    exit;
}

// World timer pauses during the flag/castle sequence.
if (global.w1_phase == 0) {
    if (global.w1_time_frames > 0) {
        global.w1_time_frames -= 1;
    }
    if (global.w1_time_frames <= 0 && p.dead == 0) {
        scr_w1_hurt_player(p, 1);
    }
}

// Authentic-style flagpole slide followed by the short walk into the castle.
if (global.w1_phase == 1) {
    target_y = 208 - p.player_h;
    p.x = global.w1_flag_x - 8;
    if (p.y < target_y) {
        p.y += 2;
    }
    if (p.y >= target_y) {
        p.y = target_y;
        global.w1_phase = 2;
        p.facing = 1;
    }
} else if (global.w1_phase == 2) {
    p.x += 2;
    p.y = 208 - p.player_h;
    p.hsp = 2;
    if (p.x >= global.w1_castle_x + 24) {
        p.x = global.w1_castle_x + 24;
        p.hsp = 0;
        global.w1_phase = 3;
    }
}

if (global.w1_phase == 1 || global.w1_phase == 2) {
    global.w1_flag_y += 4;
    if (global.w1_flag_y > 192) {
        global.w1_flag_y = 192;
    }
}

if (global.w1_bump_timer > 0) {
    global.w1_bump_timer -= 1;
}

// Smooth NES-like horizontal follow; the player stays near screen x=112 after the opening.
view_xview[0] = floor(p.x - 112);
if (view_xview[0] < 0) {
    view_xview[0] = 0;
}
if (view_xview[0] > global.w1_width - 256) {
    view_xview[0] = global.w1_width - 256;
}
view_yview[0] = 0;

// Restart from the level if the player wants another run after either ending state.
if ((global.w1_phase == 3 || global.w1_phase == 4) && keyboard_check_pressed(vk_enter)) {
    room_restart();
}
