/// obj_world1 - Clean Up event
/// Release the tile grid when leaving or restarting this room.

if (ds_exists(global.w1_map, ds_type_grid)) {
    ds_grid_destroy(global.w1_map);
}
