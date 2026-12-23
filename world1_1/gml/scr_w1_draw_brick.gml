/// scr_w1_draw_brick(x, y)
/// Authentic 16x16 brick block assembled from ROM BG CHR tiles 0x45 and 0x47.

var x, y;
x = argument0;
y = argument1;

scr_w1_draw_bg_chr(69, x, y, 1);
scr_w1_draw_bg_chr(69, x + 8, y, 1);
scr_w1_draw_bg_chr(71, x, y + 8, 1);
scr_w1_draw_bg_chr(71, x + 8, y + 8, 1);
