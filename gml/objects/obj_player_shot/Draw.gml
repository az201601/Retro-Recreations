/// obj_player_shot — Draw Event (depth = -2)
// Draws the active player/Option projectile snapped to integer pixels.

switch (s_type)
{
    case 0: // SHOT_NORMAL
        draw_sprite(spr_shot, 0, floor(x), floor(y));
        break;
    case 1: // SHOT_LASER
        draw_sprite(spr_laser, 0, floor(x), floor(y));
        break;
    case 2: // SHOT_DOUBLE
        draw_sprite(spr_double, 0, floor(x), floor(y));
        break;
    case 3: // SHOT_MISSILE
        if (on_ground)
        {
            draw_sprite(spr_missile_ground, 0, floor(x), floor(y));
        }
        else
        {
            draw_sprite(spr_missile_fall, 0, floor(x), floor(y));
        }
        break;
}
