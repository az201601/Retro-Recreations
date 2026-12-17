/// obj_enemy_bullet — Draw Event (depth = -16)

if (is_laser)
{
    draw_sprite(spr_big_core_laser, 0, floor(x), floor(y));
}
else
{
    draw_sprite(spr_enemy_bullet, 0, floor(x), floor(y));
}
