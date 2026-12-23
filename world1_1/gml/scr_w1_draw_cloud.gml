/// scr_w1_draw_cloud(x, y)
/// A small outlined 8-bit cloud built from square pixels.

var x, y;
x = argument0;
y = argument1;
draw_set_color(c_black);
draw_rectangle(x + 8, y + 3, x + 31, y + 17, false);
draw_rectangle(x + 2, y + 8, x + 37, y + 18, false);
draw_rectangle(x + 9, y + 1, x + 21, y + 18, false);
draw_rectangle(x + 24, y + 5, x + 32, y + 18, false);
draw_set_color(c_white);
draw_rectangle(x + 9, y + 4, x + 30, y + 15, false);
draw_rectangle(x + 4, y + 9, x + 35, y + 16, false);
draw_rectangle(x + 10, y + 2, x + 20, y + 15, false);
draw_rectangle(x + 25, y + 6, x + 30, y + 15, false);
draw_set_color(make_color_rgb(220, 240, 255));
draw_rectangle(x + 5, y + 14, x + 34, y + 15, false);
