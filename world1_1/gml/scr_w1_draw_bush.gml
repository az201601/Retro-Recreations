/// scr_w1_draw_bush(x, ground_y, pixel_width)
/// Low, square-edged bush used as overworld scenery.

var x, base_y, width_px;
x = argument0;
base_y = argument1;
width_px = argument2;
draw_set_color(make_color_rgb(0, 70, 0));
draw_rectangle(x + 6, base_y - 16, x + width_px - 7, base_y - 1, false);
draw_rectangle(x + 1, base_y - 10, x + width_px - 2, base_y - 1, false);
draw_set_color(make_color_rgb(0, 170, 0));
draw_rectangle(x + 8, base_y - 14, x + width_px - 9, base_y - 3, false);
draw_rectangle(x + 3, base_y - 8, x + width_px - 4, base_y - 2, false);
draw_set_color(make_color_rgb(130, 211, 16));
draw_rectangle(x + 10, base_y - 14, x + 16, base_y - 12, false);
draw_rectangle(x + 25, base_y - 11, x + 31, base_y - 9, false);
