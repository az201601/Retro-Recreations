/// scr_w1_map_pipe(world_x, tile_height)
/// A two-tile-wide green pipe, standing on the ground.

var tx, top_row, row;
tx = floor(argument0 / 16);
top_row = 13 - argument1;
if (tx < 0 || tx + 1 >= global.w1_cols || top_row < 0) {
    return;
}
ds_grid_set(global.w1_map, tx, top_row, 5);
ds_grid_set(global.w1_map, tx + 1, top_row, 6);
for (row = top_row + 1; row < 13; row += 1) {
    ds_grid_set(global.w1_map, tx, row, 7);
    ds_grid_set(global.w1_map, tx + 1, row, 8);
}
