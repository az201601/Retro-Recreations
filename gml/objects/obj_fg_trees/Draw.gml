/// obj_fg_trees — Draw Event (depth = -8)

var sx;
sx = floor(global.scroll_x);

if (sx < 2048)
{
    draw_background(bg_stage1_trees_part0, -sx, 0);
}
if (sx + global.SCREEN_W > 2048)
{
    draw_background(bg_stage1_trees_part1, 2048 - sx, 0);
}
