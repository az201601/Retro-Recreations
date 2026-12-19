/// obj_enemy — Draw Event (Step 8)
var spr;
if (is_secret) exit;
spr = spr_garun_blue;
switch (type)
{
    case global.ET_GARUN:
        if (is_red) spr = spr_garun_red; else spr = spr_garun_blue;
        break;
    case global.ET_FAN:
        if (is_red) spr = spr_fan_red; else spr = spr_fan_blue;
        break;
    case global.ET_JUMPER:
        if (is_red) spr = spr_jumper_red; else spr = spr_jumper_blue;
        break;
    case global.ET_RUGAL:
        if (is_red) spr = spr_rugal_red; else spr = spr_rugal_blue;
        break;
}
draw_sprite(spr, frame_idx, floor(x), floor(y));
