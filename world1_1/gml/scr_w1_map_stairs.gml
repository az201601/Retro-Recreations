/// scr_w1_map_stairs(world_x, tile_width)
/// Creates a brick staircase that rises one 16px step per column to the right.

var tx, i, j, row;
tx = floor(argument0 / 16);
for (i = 0; i < argument1; i += 1) {
    for (j = 0; j <= i; j += 1) {
        row = 12 - j;
        if (tx + i >= 0 && tx + i < global.w1_cols && row >= 0 && row < global.w1_rows) {
            ds_grid_set(global.w1_map, tx + i, row, 9);
        }
    }
}
