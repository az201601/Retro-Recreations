/// obj_world1 - Draw Begin event
/// World art is drawn before Mario, enemies, and the HUD. All coordinates are room pixels.

var i, left, right, cx, cy, tile, castle_x, flag_x, flag_y;

draw_set_alpha(1);
draw_set_color(make_color_rgb(93, 150, 255));
draw_rectangle(view_xview[0], 0, view_xview[0] + 255, 239, false);

// Clouds, hills, and bushes are deterministic scenery so this stays reproducible.
scr_w1_draw_cloud(48, 40);
scr_w1_draw_cloud(200, 64);
scr_w1_draw_cloud(400, 48);
scr_w1_draw_cloud(640, 32);
scr_w1_draw_cloud(832, 56);
scr_w1_draw_cloud(1024, 40);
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

scr_w1_draw_hill(0, 208, 64, 40);
scr_w1_draw_hill(176, 208, 80, 48);
scr_w1_draw_hill(528, 208, 96, 48);
scr_w1_draw_hill(832, 208, 64, 32);
scr_w1_draw_hill(1168, 208, 80, 40);
scr_w1_draw_hill(1680, 208, 96, 48);
scr_w1_draw_hill(2320, 208, 80, 40);
scr_w1_draw_hill(2784, 208, 96, 48);
scr_w1_draw_hill(3008, 208, 64, 32);

scr_w1_draw_bush(280, 208, 40);
scr_w1_draw_bush(720, 208, 48);
scr_w1_draw_bush(1000, 208, 40);
scr_w1_draw_bush(1440, 208, 48);
scr_w1_draw_bush(1872, 208, 40);
scr_w1_draw_bush(2584, 208, 48);
scr_w1_draw_bush(3104, 208, 40);

// Small brick castle at the far end. Ground tiles are drawn over its bottom edge below.
castle_x = global.w1_castle_x;
draw_set_color(make_color_rgb(79, 36, 0));
draw_rectangle(castle_x, 160, castle_x + 63, 207, false);
draw_set_color(make_color_rgb(203, 77, 12));
draw_rectangle(castle_x + 3, 166, castle_x + 60, 207, false);
draw_rectangle(castle_x + 5, 152, castle_x + 19, 166, false);
draw_rectangle(castle_x + 24, 144, castle_x + 39, 166, false);
draw_rectangle(castle_x + 44, 152, castle_x + 58, 166, false);
draw_set_color(make_color_rgb(92, 42, 0));
draw_rectangle(castle_x + 3, 178, castle_x + 60, 180, false);
draw_rectangle(castle_x + 18, 166, castle_x + 20, 207, false);
draw_rectangle(castle_x + 39, 166, castle_x + 41, 207, false);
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
