/// scr_w1_map_set(world_x, world_y, tile_id)
/// Tile IDs: 1 ground, 2 brick, 3 coin block, 4 used block, 5-8 pipe parts,
/// 9 staircase brick, 12 power-up block, 13 hidden coin block, 14 hidden 1-up block.

var tx, ty;
tx = floor(argument0 / 16);
ty = floor(argument1 / 16);
if (tx >= 0 && tx < global.w1_cols && ty >= 0 && ty < global.w1_rows) {
    ds_grid_set(global.w1_map, tx, ty, argument2);
}
