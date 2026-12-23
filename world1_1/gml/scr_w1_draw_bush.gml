/// scr_w1_draw_bush(x, ground_y, pixel_width)
/// Authentic 64x16 overworld bush from BG CHR tiles $35..$38 and $25, palette 0.

var x, base_y;
x = argument0;
base_y = argument1;
draw_set_color(c_white);
draw_set_alpha(1);

// Top leaf row (the two end cells are transparent).
scr_w1_draw_bg_chr(54, x + 8, base_y - 16, 0);
scr_w1_draw_bg_chr(55, x + 16, base_y - 16, 0);
scr_w1_draw_bg_chr(54, x + 24, base_y - 16, 0);
scr_w1_draw_bg_chr(55, x + 32, base_y - 16, 0);
scr_w1_draw_bg_chr(54, x + 40, base_y - 16, 0);
scr_w1_draw_bg_chr(55, x + 48, base_y - 16, 0);

// Lower row: original scalloped silhouette and leaf pattern.
scr_w1_draw_bg_chr(53, x, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 8, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 16, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 24, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 32, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 40, base_y - 8, 0);
scr_w1_draw_bg_chr(37, x + 48, base_y - 8, 0);
scr_w1_draw_bg_chr(56, x + 56, base_y - 8, 0);

draw_set_color(c_white);
draw_set_alpha(1);
