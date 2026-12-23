/// obj_w1_enemy - Draw event
/// Simple square-pixel Goomba and Koopa art, drawn without additional sprite assets.

if (kind == 0) {
    if (state == 1) {
        draw_set_color(make_color_rgb(72, 28, 0));
        draw_rectangle(x + 2, y + 10, x + 13, y + 14, false);
        draw_set_color(make_color_rgb(203, 77, 12));
        draw_rectangle(x + 4, y + 10, x + 11, y + 12, false);
        draw_set_color(c_black);
        draw_rectangle(x, y + 14, x + 5, y + 15, false);
        draw_rectangle(x + 10, y + 14, x + 15, y + 15, false);
    } else {
        draw_set_color(c_black);
        draw_ellipse(x + 1, y + 1, x + 14, y + 13, false);
        draw_set_color(make_color_rgb(203, 77, 12));
        draw_ellipse(x + 2, y + 2, x + 13, y + 12, false);
        draw_set_color(c_white);
        draw_rectangle(x + 4, y + 5, x + 6, y + 8, false);
        draw_rectangle(x + 9, y + 5, x + 11, y + 8, false);
        draw_set_color(c_black);
        draw_rectangle(x + 5, y + 7, x + 6, y + 8, false);
        draw_rectangle(x + 10, y + 7, x + 11, y + 8, false);
        draw_rectangle(x, y + 13, x + 6, y + 15, false);
        draw_rectangle(x + 9, y + 13, x + 15, y + 15, false);
        draw_set_color(make_color_rgb(255, 190, 90));
        draw_rectangle(x + 5, y + 10, x + 10, y + 11, false);
    }
} else {
    if (state == 2) {
        draw_set_color(c_black);
        draw_ellipse(x + 1, y + 5, x + 14, y + 15, false);
        draw_set_color(make_color_rgb(0, 100, 0));
        draw_ellipse(x + 2, y + 6, x + 13, y + 14, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_rectangle(x + 5, y + 7, x + 7, y + 12, false);
        draw_rectangle(x + 9, y + 7, x + 11, y + 12, false);
    } else {
        draw_set_color(c_black);
        draw_ellipse(x + 2, y + 2, x + 13, y + 14, false);
        draw_set_color(make_color_rgb(0, 100, 0));
        draw_ellipse(x + 3, y + 3, x + 12, y + 13, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_ellipse(x + 3, y + 7, x + 12, y + 14, false);
        draw_set_color(make_color_rgb(203, 77, 12));
        draw_rectangle(x + 1, y + 4, x + 14, y + 10, false);
        draw_set_color(make_color_rgb(255, 190, 90));
        draw_rectangle(x + 10, y + 5, x + 14, y + 8, false);
        draw_set_color(c_black);
        draw_rectangle(x + 12, y + 6, x + 13, y + 7, false);
        draw_rectangle(x + 3, y + 13, x + 6, y + 15, false);
        draw_rectangle(x + 10, y + 13, x + 13, y + 15, false);
    }
}

draw_set_color(c_white);
