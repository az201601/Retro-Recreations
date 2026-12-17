/// obj_game — Draw Event (depth = 100, behind all sprites)
// Draws the two GMS 1.4-safe (<=2048px) Stage 1 playfield background chunks.

var sx;
sx = floor(global.scroll_x);

draw_set_colour(c_black);
draw_rectangle(0, 0, global.SCREEN_W - 1, global.SCREEN_H - 1, false);
draw_set_colour(c_white);

if (sx < 2048)
{
    draw_background(bg_stage1_part0, -sx, 0);
}
if (sx + global.SCREEN_W > 2048)
{
    draw_background(bg_stage1_part1, 2048 - sx, 0);
}
