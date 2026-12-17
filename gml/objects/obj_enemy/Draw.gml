/// obj_enemy — Draw Event

var spr, use_red;
if (is_secret)
{
    exit; // Invisible bonus trigger ($27 1UP, $29 5000)
}

spr = noone;
use_red = is_red;

switch (etype)
{
    case global.ET_GARUN:
        if (use_red) spr = spr_garun_red; else spr = spr_garun_blue;
        break;
    case global.ET_FAN:
        if (use_red) spr = spr_fan_red; else spr = spr_fan_blue;
        break;
    case global.ET_JUMPER:
        if (use_red) spr = spr_jumper_red; else spr = spr_jumper_blue;
        break;
    case global.ET_DUCKER_FLOOR:
        if (use_red) spr = spr_ducker_floor_red; else spr = spr_ducker_floor_blue;
        break;
    case global.ET_DUCKER_CEIL:
        if (use_red) spr = spr_ducker_ceil_red; else spr = spr_ducker_ceil_blue;
        break;
    case global.ET_RUGAL:
        if (use_red) spr = spr_rugal_red; else spr = spr_rugal_blue;
        break;
    case global.ET_RUSH_FLOOR:
    case global.ET_RUSH_CEIL:
        spr = spr_rush;
        break;
    case global.ET_VOLCANO_ROCK:
        spr = spr_volcano_rock;
        break;
    case global.ET_HATCH_FLOOR:
        // Visually turns red at dmg >= 3 without marking is_red (no capsule drop)
        if (use_red || dmg >= 3) spr = spr_hatch_floor_red; else spr = spr_hatch_floor_blue;
        break;
    case global.ET_HATCH_CEIL:
        if (use_red || dmg >= 3) spr = spr_hatch_ceil_red; else spr = spr_hatch_ceil_blue;
        break;
    case global.ET_TURRET_FLOOR:
        if (use_red) spr = spr_turret_floor_red; else spr = spr_turret_floor_blue;
        break;
    case global.ET_TURRET_CEIL:
        if (use_red) spr = spr_turret_ceil_red; else spr = spr_turret_ceil_blue;
        break;
}

if (spr != noone)
{
    draw_sprite(spr, frame_idx, floor(x), floor(y));
}
