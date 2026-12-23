/// scr_w1_draw_cloud(x, y)
/// Authentic 32x24 cloud tilemap from World 1-1 BG CHR ($35..$3C), palette 2.

var x, y;
x = argument0;
y = argument1;
draw_set_color(c_white);
draw_set_alpha(1);

// Top row: two raised lobes.
scr_w1_draw_bg_chr(54, x + 8, y, 2);
scr_w1_draw_bg_chr(55, x + 16, y, 2);

// Middle row: cloud body and outlined ends.
scr_w1_draw_bg_chr(53, x, y + 8, 2);
scr_w1_draw_bg_chr(37, x + 8, y + 8, 2);
scr_w1_draw_bg_chr(37, x + 16, y + 8, 2);
scr_w1_draw_bg_chr(56, x + 24, y + 8, 2);

// Lower scalloped edge.
scr_w1_draw_bg_chr(57, x, y + 16, 2);
scr_w1_draw_bg_chr(58, x + 8, y + 16, 2);
scr_w1_draw_bg_chr(59, x + 16, y + 16, 2);
scr_w1_draw_bg_chr(60, x + 24, y + 16, 2);

draw_set_color(c_white);
draw_set_alpha(1);
