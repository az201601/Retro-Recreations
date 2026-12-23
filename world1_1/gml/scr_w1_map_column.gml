/// scr_w1_map_column(world_x, world_y, tile_count, tile_id)

var tx, ty, i;
tx = floor(argument0 / 16);
ty = floor(argument1 / 16);
for (i = 0; i < argument2; i += 1) {
    if (tx >= 0 && tx < global.w1_cols && ty + i >= 0 && ty + i < global.w1_rows) {
        ds_grid_set(global.w1_map, tx, ty + i, argument3);
    }
}
