// obj_gameplay_opening: Draw. All assets use origin (0, 0).
var camera_x, tile, sx, pose;
camera_x = floor(opening_camera);
// The original opening backdrop is exactly 128 pixels wide and repeats.
for (tile = 0; tile < 3; tile += 1) {
    draw_sprite(spr_opening_background, 0, tile * 128 - camera_x, 0);
}
if (opening_frame >= 2) {
    // HUD is screen-space. Egg and player are in world-space.
    draw_sprite(spr_opening_hud, 0, 0, 0);
    draw_sprite(spr_opening_egg, 0, 8 - camera_x, 152);
    sx = floor(opening_world_x) - camera_x;
    if (opening_jump_frame >= 0) {
        if (opening_facing > 0) {
            draw_sprite(spr_opening_jump, 0, sx, 137 + opening_jump_y[opening_jump_frame]);
        } else {
            draw_sprite_ext(spr_opening_jump, 0, sx + 20, 137 + opening_jump_y[opening_jump_frame], -1, 1, 0, c_white, 1);
        }
    } else if (opening_moving_frame > 0) {
        pose = floor(opening_moving_frame / 5) mod 4;
        if (opening_facing > 0) draw_sprite(spr_opening_walk_right, pose, sx, 137);
        else draw_sprite(spr_opening_walk_left, pose, sx, 137);
    } else {
        pose = floor((opening_frame - 2) / 9) mod 2;
        if (opening_facing > 0) draw_sprite(spr_opening_idle, pose, sx, 137);
        else draw_sprite_ext(spr_opening_idle, pose, sx + 16, 137, -1, 1, 0, c_white, 1);
    }
}
