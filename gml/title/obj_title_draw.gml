// obj_title: Draw event. Room and application surface are both 256 x 240.
if (title_phase == 2) {
    draw_clear(c_black);
} else if (title_frame < 8) {
    // Initial NES palette before the blue title backdrop is enabled.
    draw_clear(make_color_rgb(117, 117, 117));
} else if (title_phase == 1) {
    // Two frames: the blue palette entry turns black and the character hides.
    draw_clear(c_black);
    draw_sprite(spr_title_art_transition, 0, 0, 0);
    if (title_frame == title_transition_frame) {
        draw_sprite(spr_title_score, 0, 144, 21);
    }
} else {
    draw_clear(make_color_rgb(36, 24, 142));
    draw_sprite(spr_title_art, 0, title_x, 0);

    var anim;
    if (!title_arrived) {
        // Walking left as the title scrolls toward its final position.
        anim = (floor((title_frame - 245) / 5) + 1000) mod 4;
        draw_sprite(spr_title_walk_left, anim, title_x + 16, 64);
    } else {
        // Faces right once the scroll reaches its final position.
        anim = floor((title_frame - title_arrival_frame) / 5) mod 4;
        draw_sprite(spr_title_walk_right, anim, 16, 64);
        if (title_frame > title_arrival_frame) {
            draw_sprite(spr_title_score, 0, 144, 21);
        }
    }
}
