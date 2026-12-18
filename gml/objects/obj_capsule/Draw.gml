/// obj_capsule — Draw Event (depth = -14)
// Draws the active red or blue power-up capsule snapped to integer pixels.

if (is_blue)
{
    draw_sprite(spr_capsule_blue, frame_idx, floor(x), floor(y));
}
else
{
    draw_sprite(spr_capsule_red, frame_idx, floor(x), floor(y));
}
