/// scr_w1_tile_at(world_x, world_y)
/// Outside the left/right course edge is solid; above/below the map is empty.

var tx, ty;
tx = floor(argument0 / 16);
ty = floor(argument1 / 16);
if (tx < 0 || tx >= global.w1_cols) {
    return 1;
}
if (ty < 0 || ty >= global.w1_rows) {
    return 0;
}
return ds_grid_get(global.w1_map, tx, ty);
