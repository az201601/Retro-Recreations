/// scr_w1_draw_hill(x, ground_y, requested_width, requested_height)
/// Original World 1-1 hill patterns assembled from BG CHR tiles in palette 0.

var x, base_y, requested_height;
x = argument0;
base_y = argument1;
requested_height = argument3;
draw_set_color(c_white);
draw_set_alpha(1);

if (requested_height <= 32) {
    // 48x24 hill variant (tiles from the next nametable page).
    scr_w1_draw_bg_chr(49, x + 16, base_y - 24, 0);
    scr_w1_draw_bg_chr(50, x + 24, base_y - 24, 0);

    scr_w1_draw_bg_chr(48, x + 8, base_y - 16, 0);
    scr_w1_draw_bg_chr(38, x + 16, base_y - 16, 0);
    scr_w1_draw_bg_chr(52, x + 24, base_y - 16, 0);
    scr_w1_draw_bg_chr(51, x + 32, base_y - 16, 0);

    scr_w1_draw_bg_chr(48, x, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 8, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 16, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 24, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 32, base_y - 8, 0);
    scr_w1_draw_bg_chr(51, x + 40, base_y - 8, 0);
} else {
    // 80x40 hill variant from the opening screen.
    scr_w1_draw_bg_chr(49, x + 32, base_y - 40, 0);
    scr_w1_draw_bg_chr(50, x + 40, base_y - 40, 0);

    scr_w1_draw_bg_chr(48, x + 24, base_y - 32, 0);
    scr_w1_draw_bg_chr(38, x + 32, base_y - 32, 0);
    scr_w1_draw_bg_chr(52, x + 40, base_y - 32, 0);
    scr_w1_draw_bg_chr(51, x + 48, base_y - 32, 0);

    scr_w1_draw_bg_chr(48, x + 16, base_y - 24, 0);
    scr_w1_draw_bg_chr(38, x + 24, base_y - 24, 0);
    scr_w1_draw_bg_chr(38, x + 32, base_y - 24, 0);
    scr_w1_draw_bg_chr(38, x + 40, base_y - 24, 0);
    scr_w1_draw_bg_chr(38, x + 48, base_y - 24, 0);
    scr_w1_draw_bg_chr(51, x + 56, base_y - 24, 0);

    scr_w1_draw_bg_chr(48, x + 8, base_y - 16, 0);
    scr_w1_draw_bg_chr(38, x + 16, base_y - 16, 0);
    scr_w1_draw_bg_chr(52, x + 24, base_y - 16, 0);
    scr_w1_draw_bg_chr(38, x + 32, base_y - 16, 0);
    scr_w1_draw_bg_chr(38, x + 40, base_y - 16, 0);
    scr_w1_draw_bg_chr(52, x + 48, base_y - 16, 0);
    scr_w1_draw_bg_chr(38, x + 56, base_y - 16, 0);
    scr_w1_draw_bg_chr(51, x + 64, base_y - 16, 0);

    scr_w1_draw_bg_chr(48, x, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 8, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 16, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 24, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 32, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 40, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 48, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 56, base_y - 8, 0);
    scr_w1_draw_bg_chr(38, x + 64, base_y - 8, 0);
    scr_w1_draw_bg_chr(51, x + 72, base_y - 8, 0);
}

draw_set_color(c_white);
draw_set_alpha(1);
