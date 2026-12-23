/// scr_w1_hit_block(world_x, world_y, player_id)
/// A coin block becomes used, a power block releases a mushroom, and big Mario can break bricks.

var tx, ty, tile, p, item;
tx = floor(argument0 / 16);
ty = floor(argument1 / 16);
if (tx < 0 || tx >= global.w1_cols || ty < 0 || ty >= global.w1_rows) {
    return;
}
tile = ds_grid_get(global.w1_map, tx, ty);
p = argument2;

global.w1_bump_x = tx;
global.w1_bump_y = ty;
global.w1_bump_timer = 8;

if (tile == 3) {
    ds_grid_set(global.w1_map, tx, ty, 4);
    global.w1_coins += 1;
    global.w1_score += 200;
} else if (tile == 12) {
    ds_grid_set(global.w1_map, tx, ty, 4);
    global.w1_score += 200;
    item = instance_create(tx * 16 + 2, ty * 16 - 12, obj_w1_item);
    item.kind = 1;
} else if (tile == 13) {
    ds_grid_set(global.w1_map, tx, ty, 4);
    global.w1_coins += 1;
    global.w1_score += 200;
} else if (tile == 14) {
    ds_grid_set(global.w1_map, tx, ty, 4);
    item = instance_create(tx * 16 + 2, ty * 16 - 12, obj_w1_item);
    item.kind = 2;
} else if (tile == 2 && p != noone && p.mario_power != 0) {
    ds_grid_set(global.w1_map, tx, ty, 0);
    global.w1_score += 50;
}
