/// obj_w1_item - Draw event
/// Power-up and 1-Up mushrooms use the original SMB sprite CHR in spr_w1_mushroom.

var frame;
frame = 0;
if (kind == 2) {
    frame = 1;
}

draw_set_color(c_white);
draw_set_alpha(1);
draw_sprite(spr_w1_mushroom, frame, x, y + 1);
draw_set_color(c_white);
draw_set_alpha(1);
