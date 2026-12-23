/// scr_w1_draw_tile(x, y, tile_id)

var x, y, tile, cx, cy, bump;
x = argument0;
y = argument1;
tile = argument2;
cx = floor(x / 16);
cy = floor(y / 16);
bump = 0;
if (global.w1_bump_timer > 0 && cx == global.w1_bump_x && cy == global.w1_bump_y) {
    bump = -abs(sin(global.w1_bump_timer * 22)) * 3;
}
y += bump;

if (tile == 1) {
    scr_w1_draw_brick(x, y);
    if (cy == 13) {
        draw_set_color(make_color_rgb(0, 170, 0));
        draw_rectangle(x, y, x + 15, y + 1, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_rectangle(x + 2, y, x + 6, y + 1, false);
        draw_rectangle(x + 11, y, x + 14, y + 1, false);
    }
} else if (tile == 2 || tile == 9) {
    scr_w1_draw_brick(x, y);
} else if (tile == 3 || tile == 12) {
    draw_set_color(make_color_rgb(92, 42, 0));
    draw_rectangle(x, y, x + 15, y + 15, false);
    draw_set_color(make_color_rgb(255, 166, 36));
    draw_rectangle(x + 1, y + 1, x + 14, y + 14, false);
    draw_set_color(make_color_rgb(255, 213, 88));
    draw_rectangle(x + 2, y + 2, x + 13, y + 4, false);
    draw_set_color(make_color_rgb(255, 238, 150));
    draw_rectangle(x + 6, y + 4, x + 10, y + 5, false);
    draw_rectangle(x + 10, y + 6, x + 11, y + 8, false);
    draw_rectangle(x + 7, y + 8, x + 10, y + 9, false);
    draw_rectangle(x + 8, y + 10, x + 9, y + 11, false);
    draw_rectangle(x + 8, y + 13, x + 9, y + 14, false);
    if (tile == 12) {
        draw_set_color(make_color_rgb(255, 242, 170));
        draw_rectangle(x + 1, y + 1, x + 2, y + 2, false);
    }
} else if (tile == 4) {
    draw_set_color(make_color_rgb(61, 37, 9));
    draw_rectangle(x, y, x + 15, y + 15, false);
    draw_set_color(make_color_rgb(156, 111, 40));
    draw_rectangle(x + 1, y + 1, x + 14, y + 14, false);
    draw_set_color(make_color_rgb(102, 68, 25));
    draw_rectangle(x + 3, y + 3, x + 12, y + 5, false);
    draw_rectangle(x + 3, y + 10, x + 12, y + 12, false);
} else if (tile == 5 || tile == 6) {
    draw_set_color(make_color_rgb(0, 70, 0));
    draw_rectangle(x, y, x + 15, y + 15, false);
    draw_set_color(make_color_rgb(0, 145, 0));
    draw_rectangle(x + 2, y + 2, x + 14, y + 14, false);
    draw_set_color(make_color_rgb(130, 211, 16));
    if (tile == 5) {
        draw_rectangle(x + 3, y + 2, x + 6, y + 14, false);
        draw_rectangle(x + 1, y + 2, x + 15, y + 5, false);
    } else {
        draw_rectangle(x + 9, y + 2, x + 12, y + 14, false);
        draw_rectangle(x, y + 2, x + 14, y + 5, false);
    }
} else if (tile == 7 || tile == 8) {
    draw_set_color(make_color_rgb(0, 76, 0));
    draw_rectangle(x, y, x + 15, y + 15, false);
    draw_set_color(make_color_rgb(0, 145, 0));
    if (tile == 7) {
        draw_rectangle(x + 2, y, x + 14, y + 15, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_rectangle(x + 4, y, x + 7, y + 15, false);
    } else {
        draw_rectangle(x + 1, y, x + 13, y + 15, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_rectangle(x + 9, y, x + 12, y + 15, false);
    }
}

draw_set_color(c_white);
