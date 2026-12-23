/// obj_w1_item - Draw event
/// Pixel-art mushroom (red cap) or 1-up mushroom (green cap).

var cap_color;
if (kind == 2) {
    cap_color = make_color_rgb(0, 170, 0);
} else {
    cap_color = make_color_rgb(219, 40, 0);
}

draw_set_color(c_black);
draw_rectangle(x + 2, y + 5, x + 13, y + 10, false);
draw_rectangle(x + 4, y + 2, x + 11, y + 13, false);
draw_set_color(cap_color);
draw_rectangle(x + 4, y + 3, x + 11, y + 8, false);
draw_rectangle(x + 2, y + 5, x + 13, y + 8, false);
draw_set_color(c_white);
draw_rectangle(x + 4, y + 5, x + 6, y + 6, false);
draw_rectangle(x + 10, y + 5, x + 12, y + 6, false);
draw_set_color(make_color_rgb(255, 190, 90));
draw_rectangle(x + 6, y + 8, x + 9, y + 14, false);
draw_set_color(c_black);
draw_rectangle(x + 5, y + 14, x + 10, y + 15, false);
draw_set_color(c_white);
