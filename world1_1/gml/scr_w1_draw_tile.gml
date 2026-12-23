/// scr_w1_draw_tile(x, y, tile_id)
/// Draw original NES World 1-1 16x16 tiles from the ROM-derived CHR sprite strips.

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

draw_set_alpha(1);
draw_set_color(c_white);

if (tile == 1) {
    // Ground: B4/B5 over B6/B7, palette 1. The CHR has the original grass lip.
    scr_w1_draw_bg_chr(180, x, y, 1);
    scr_w1_draw_bg_chr(181, x + 8, y, 1);
    scr_w1_draw_bg_chr(182, x, y + 8, 1);
    scr_w1_draw_bg_chr(183, x + 8, y + 8, 1);
} else if (tile == 2 || tile == 9) {
    // Bricks and staircase blocks share the original brick tile.
    scr_w1_draw_brick(x, y);
} else if (tile == 3 || tile == 12) {
    // Question block (and the special 1-up question block), palette 3.
    scr_w1_draw_bg_chr(83, x, y, 3);
    scr_w1_draw_bg_chr(84, x + 8, y, 3);
    scr_w1_draw_bg_chr(85, x, y + 8, 3);
    scr_w1_draw_bg_chr(86, x + 8, y + 8, 3);
} else if (tile == 4) {
    // Used block: CHR 0x57-0x5A in BG palette 3.
    scr_w1_draw_bg_chr(87, x, y, 3);
    scr_w1_draw_bg_chr(88, x + 8, y, 3);
    scr_w1_draw_bg_chr(89, x, y + 8, 3);
    scr_w1_draw_bg_chr(90, x + 8, y + 8, 3);
} else if (tile == 5) {
    // Pipe top, left half (four 8x8 CHR cells).
    scr_w1_draw_bg_chr(96, x, y, 0);
    scr_w1_draw_bg_chr(97, x + 8, y, 0);
    scr_w1_draw_bg_chr(100, x, y + 8, 0);
    scr_w1_draw_bg_chr(101, x + 8, y + 8, 0);
} else if (tile == 6) {
    // Pipe top, right half.
    scr_w1_draw_bg_chr(98, x, y, 0);
    scr_w1_draw_bg_chr(99, x + 8, y, 0);
    scr_w1_draw_bg_chr(102, x, y + 8, 0);
    scr_w1_draw_bg_chr(103, x + 8, y + 8, 0);
} else if (tile == 7) {
    // Repeating pipe body, left half.
    scr_w1_draw_bg_chr(104, x, y, 0);
    scr_w1_draw_bg_chr(105, x + 8, y, 0);
    scr_w1_draw_bg_chr(104, x, y + 8, 0);
    scr_w1_draw_bg_chr(105, x + 8, y + 8, 0);
} else if (tile == 8) {
    // Repeating pipe body, right half.
    scr_w1_draw_bg_chr(38, x, y, 0);
    scr_w1_draw_bg_chr(106, x + 8, y, 0);
    scr_w1_draw_bg_chr(38, x, y + 8, 0);
    scr_w1_draw_bg_chr(106, x + 8, y + 8, 0);
}

draw_set_color(c_white);
draw_set_alpha(1);
