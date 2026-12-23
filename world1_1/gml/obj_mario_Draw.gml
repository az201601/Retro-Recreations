/// obj_mario - Draw event
/// Uses spr_mario_stand from the existing title package; negative X scale mirrors left-facing Mario.

if (dead != 0 && dead_timer > 4 && dead_timer mod 4 < 2) {
    exit;
}
if (invuln > 0 && invuln mod 8 < 4) {
    exit;
}

if (facing >= 0) {
    if (mario_power == 0) {
        draw_sprite_ext(spr_mario_stand, 0, x, y, 1, 1, 0, c_white, 1);
    } else {
        draw_sprite_ext(spr_mario_stand, 0, x, y, 1, 2, 0, c_white, 1);
    }
} else {
    if (mario_power == 0) {
        draw_sprite_ext(spr_mario_stand, 0, x + 16, y, -1, 1, 0, c_white, 1);
    } else {
        draw_sprite_ext(spr_mario_stand, 0, x + 16, y, -1, 2, 0, c_white, 1);
    }
}
