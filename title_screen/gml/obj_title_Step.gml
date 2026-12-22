/// obj_title - Step event (GameMaker Studio 1.4.1760, room_speed = 60)

if (phase == 0) {
    // --- Title screen idle ---

    // Authentic NES coin color shimmer in PALRAM[13] (BG palette 3, color 1):
    //   $27 (orange, 255,154,56) for 24 frames
    //   $17 (brown,  203,77,12) for 8 frames
    //   $07 (dark red, 125,8,0) for 8 frames
    //   $17 (brown,  203,77,12) for 8 frames
    // Period = 48 frames (0.8s at 60 fps).
    coin_t = (coin_t + 1) mod 48;
    if (coin_t < 24) {
        coin_sub = 0;   // spr_coin subimage 0 = $27
    } else if (coin_t < 32) {
        coin_sub = 1;   // spr_coin subimage 1 = $17
    } else if (coin_t < 40) {
        coin_sub = 2;   // spr_coin subimage 2 = $07
    } else {
        coin_sub = 1;   // back to $17 for the final 8 frames
    }

    // SELECT switches mushroom cursor between 1P (y=144) and 2P (y=160).
    // On real NES, SELECT does NOT move text and makes NO sound on the title screen.
    if (keyboard_check_pressed(SELECT_KEY)) {
        menu_index = 1 - menu_index;   // 0 <-> 1
    }

    // UP, DOWN and A intentionally do nothing (matches real SMB1 title screen).

    // START begins the authentic transition to the WORLD 1-1 lives card.
    // Real NES title, SELECT and START produce zero sound here (Overworld BGM starts in level).
    if (keyboard_check_pressed(START_KEY)) {
        phase = 1;
        sk = 0;         // sk=0 is drawn immediately on this START press frame
    }
} else {
    // --- START -> WORLD 1-1 sequence ---
    // Total time on screen before room_goto = 145 frames (sk = 0..144, about 2.42s at 60 fps).
    sk += 1;
    if (sk >= 145) {
        // Lives card has been fully shown for sk=9..144 (136 frames).
        room_goto(target_room);
    }
}
