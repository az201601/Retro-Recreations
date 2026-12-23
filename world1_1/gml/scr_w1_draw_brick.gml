/// scr_w1_draw_brick(x, y)
/// Warm NES-style brick tile for blocks, stairs, and the ground fill.

var x, y;
x = argument0;
y = argument1;
draw_set_color(make_color_rgb(76, 32, 0));
draw_rectangle(x, y, x + 15, y + 15, false);
draw_set_color(make_color_rgb(203, 77, 12));
draw_rectangle(x + 1, y + 1, x + 14, y + 14, false);
draw_set_color(make_color_rgb(240, 130, 42));
draw_rectangle(x + 2, y + 2, x + 13, y + 6, false);
draw_set_color(make_color_rgb(94, 39, 0));
draw_rectangle(x, y + 7, x + 15, y + 8, false);
draw_rectangle(x + 7, y, x + 8, y + 6, false);
draw_rectangle(x + 3, y + 9, x + 4, y + 15, false);
draw_rectangle(x + 11, y + 9, x + 12, y + 15, false);
