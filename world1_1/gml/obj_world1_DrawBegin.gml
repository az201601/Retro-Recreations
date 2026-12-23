/// obj_world1 - Draw Begin event
/// World art is drawn before Mario, enemies, and the HUD. All coordinates are room pixels.

var i, left, right, cx, cy, tile, castle_x, flag_x, flag_y;

draw_set_alpha(1);
draw_set_color(make_color_rgb(93, 150, 255));
draw_rectangle(view_xview[0], 0, view_xview[0] + 255, 239, false);

// Deterministic scenery uses the original World 1-1 CHR tiles and palette groups.
// The first screen is aligned to the ROM reference: cloud x=136, hill x=0, bush x=184.
scr_w1_draw_cloud(136, 48);
scr_w1_draw_cloud(312, 32);
scr_w1_draw_cloud(440, 48);
scr_w1_draw_cloud(472, 48);
scr_w1_draw_cloud(584, 32);
scr_w1_draw_cloud(616, 32);
scr_w1_draw_cloud(904, 48);
scr_w1_draw_cloud(1112, 56);
scr_w1_draw_cloud(1232, 56);
scr_w1_draw_cloud(1424, 32);
scr_w1_draw_cloud(1632, 48);
scr_w1_draw_cloud(1840, 40);
scr_w1_draw_cloud(2072, 56);
scr_w1_draw_cloud(2312, 32);
scr_w1_draw_cloud(2536, 48);
scr_w1_draw_cloud(2800, 40);
scr_w1_draw_cloud(3056, 56);
scr_w1_draw_cloud(3296, 32);

scr_w1_draw_hill(0, 208, 80, 40);
scr_w1_draw_hill(256, 208, 48, 24);
scr_w1_draw_hill(776, 208, 64, 32);
scr_w1_draw_hill(1168, 208, 80, 40);
scr_w1_draw_hill(1680, 208, 96, 48);
scr_w1_draw_hill(2320, 208, 80, 40);
scr_w1_draw_hill(2784, 208, 96, 48);
scr_w1_draw_hill(3008, 208, 64, 32);

scr_w1_draw_bush(184, 208, 64);
scr_w1_draw_bush(384, 208, 40);
scr_w1_draw_bush(656, 208, 48);
scr_w1_draw_bush(1000, 208, 40);
scr_w1_draw_bush(1440, 208, 48);
scr_w1_draw_bush(1872, 208, 40);
scr_w1_draw_bush(2584, 208, 48);
scr_w1_draw_bush(3104, 208, 40);

// Far-end castle uses the same original ROM brick tile as the course blocks.
castle_x = global.w1_castle_x;
draw_set_color(c_white);
for (i = 0; i < 4; i += 1) {
    scr_w1_draw_brick(castle_x + i * 16, 160);
    scr_w1_draw_brick(castle_x + i * 16, 176);
    scr_w1_draw_brick(castle_x + i * 16, 192);
}
scr_w1_draw_brick(castle_x, 144);
scr_w1_draw_brick(castle_x + 24, 144);
scr_w1_draw_brick(castle_x + 48, 144);

// Keep the castle doorway open over the tiled masonry.
draw_set_color(c_black);
draw_ellipse(castle_x + 25, 185, castle_x + 39, 207, false);
draw_rectangle(castle_x + 25, 196, castle_x + 39, 207, false);

// Only draw collision tiles that can intersect this view.
left = floor(view_xview[0] / 16);
right = floor((view_xview[0] + 255) / 16);
if (left < 0) {
    left = 0;
}
if (right >= global.w1_cols) {
    right = global.w1_cols - 1;
}
for (cx = left; cx <= right; cx += 1) {
    for (cy = 0; cy < global.w1_rows; cy += 1) {
        tile = ds_grid_get(global.w1_map, cx, cy);
        if (tile > 0 && tile != 13 && tile != 14) {
            scr_w1_draw_tile(cx * 16, cy * 16, tile);
        }
    }
}

// Flagpole and pennant. The pennant moves down while Mario slides.
flag_x = global.w1_flag_x;
flag_y = global.w1_flag_y;
draw_set_color(c_black);
draw_rectangle(flag_x - 2, 48, flag_x + 2, 208, false);
draw_set_color(make_color_rgb(130, 211, 16));
draw_rectangle(flag_x - 1, 48, flag_x + 1, 207, false);
draw_ellipse(flag_x - 4, 42, flag_x + 4, 50, false);
draw_set_color(make_color_rgb(0, 170, 0));
draw_rectangle(flag_x - 24, flag_y, flag_x - 9, flag_y + 4, false);
draw_rectangle(flag_x - 20, flag_y + 5, flag_x - 9, flag_y + 9, false);
draw_rectangle(flag_x - 16, flag_y + 10, flag_x - 9, flag_y + 14, false);

draw_set_color(c_white);
draw_set_alpha(1);
