/// scr_w1_map_hole(world_x, tile_width)
/// Opens both ground rows at the indicated x coordinate.

var tx, i;
tx = floor(argument0 / 16);
for (i = 0; i < argument1; i += 1) {
    if (tx + i >= 0 && tx + i < global.w1_cols) {
        ds_grid_set(global.w1_map, tx + i, 13, 0);
        ds_grid_set(global.w1_map, tx + i, 14, 0);
    }
}
