/// obj_w1_enemy - Draw event
/// Goomba and Koopa pixels are decoded from the original SMB sprite CHR.

var frame;
frame = 0;
draw_set_color(c_white);
draw_set_alpha(1);

if (kind == 0) {
    // spr_w1_goomba: frame 0 faces right; frame 1 faces left.
    if (hsp < 0) {
        frame = 1;
    }
    if (state == 1) {
        // Flattened Goomba; retain the original ROM pixels for the short stomp animation.
        draw_sprite_ext(spr_w1_goomba, frame, x, y + 9, 1, 0.5, 0, c_white, 1);
    } else {
        draw_sprite(spr_w1_goomba, frame, x, y + 1);
    }
} else {
    // The optional Koopa uses its own ROM CHR sprite and mirrors with its travel direction.
    if (hsp < 0) {
        frame = 1;
    }
    if (state == 2) {
        // Shell state is a compact, squashed version of the same original sprite.
        draw_sprite_ext(spr_w1_koopa, frame, x, y + 8, 1, 0.5, 0, c_white, 1);
    } else {
        draw_sprite(spr_w1_koopa, frame, x, y + 1);
    }
}

draw_set_color(c_white);
draw_set_alpha(1);
