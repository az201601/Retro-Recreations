/// obj_world1 - Create event (GameMaker Studio 1.4.1760)
/// Builds a scrollable 256x240 World 1-1 course using a 16x16 collision grid.
/// Place exactly one obj_world1 instance in rm_world1_1; this object spawns the player and enemies.

var tx, p;

// The existing title package uses these shared resources for its HUD and player art.
global.smb_charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-";

global.w1_cols = 216;
global.w1_rows = 15;
global.w1_width = global.w1_cols * 16;
global.w1_map = ds_grid_create(global.w1_cols, global.w1_rows);
ds_grid_clear(global.w1_map, 0);

// Ground: two rows at the bottom of the 240px playfield.
for (tx = 0; tx < global.w1_cols; tx += 1) {
    ds_grid_set(global.w1_map, tx, 13, 1);
    ds_grid_set(global.w1_map, tx, 14, 1);
}

// The three open pits from the World 1-1 route.
scr_w1_map_hole(1104, 2);
scr_w1_map_hole(1376, 3);
scr_w1_map_hole(2448, 2);

// Object Y values are relative to the playfield below the 32px HUD; add 32px here.
// Opening blocks, including the first mushroom block.
scr_w1_map_set(256, 144, 3);
scr_w1_map_row(320, 144, 5, 2);
scr_w1_map_set(336, 144, 12);
scr_w1_map_set(352, 80, 3);
scr_w1_map_set(368, 144, 3);

// Pipes (x, number of 16px tile rows tall).
scr_w1_map_pipe(448, 2);
scr_w1_map_pipe(608, 3);
scr_w1_map_pipe(736, 4);
scr_w1_map_pipe(912, 4);

// Hidden 1-up block above the route; it is solid but not drawn until struck.
scr_w1_map_set(1024, 128, 14);

// First pit approach and the high brick/question-block runs.
scr_w1_map_row(1232, 144, 3, 2);
scr_w1_map_set(1248, 144, 12);
scr_w1_map_row(1280, 80, 8, 2);
scr_w1_map_row(1456, 80, 3, 2);
scr_w1_map_set(1504, 80, 3);
scr_w1_map_set(1504, 144, 3);
scr_w1_map_set(1600, 144, 2);
scr_w1_map_set(1616, 144, 12);
scr_w1_map_set(1696, 144, 3);
scr_w1_map_set(1744, 80, 12);
scr_w1_map_set(1744, 144, 3);
scr_w1_map_set(1792, 144, 3);

// Brick groups, floating question blocks, and the first stair set.
scr_w1_map_set(1888, 144, 2);
scr_w1_map_row(1936, 80, 3, 2);
scr_w1_map_row(2048, 80, 4, 2);
scr_w1_map_set(2064, 80, 3);
scr_w1_map_set(2080, 80, 3);
scr_w1_map_row(2064, 144, 2, 2);
scr_w1_map_stairs(2144, 4);

// Descending block runs from the original object stream.
scr_w1_map_column(2240, 144, 4, 2);
scr_w1_map_column(2256, 160, 3, 2);
scr_w1_map_column(2272, 176, 2, 2);
scr_w1_map_column(2288, 192, 1, 2);
scr_w1_map_stairs(2368, 4);
scr_w1_map_column(2432, 144, 4, 2);
scr_w1_map_column(2480, 144, 4, 2);
scr_w1_map_column(2496, 160, 3, 2);
scr_w1_map_column(2512, 176, 2, 2);
scr_w1_map_column(2528, 192, 1, 2);

// Final pipes, blocks, and the long staircase leading to the flagpole.
scr_w1_map_pipe(2608, 2);
scr_w1_map_row(2688, 144, 2, 2);
scr_w1_map_set(2720, 144, 3);
scr_w1_map_set(2736, 144, 2);
scr_w1_map_pipe(2864, 2);
scr_w1_map_stairs(2896, 9);

global.w1_flag_x = 3168;
global.w1_flag_y = 64;
global.w1_castle_x = 3248;
global.w1_phase = 0;             // 0 play, 1 flag slide, 2 auto-run, 3 clear, 4 game over
global.w1_score = 0;
global.w1_coins = 0;
global.w1_lives = 3;
global.w1_time_frames = 400 * 60;
global.w1_bump_x = -1;
global.w1_bump_y = -1;
global.w1_bump_timer = 0;

// Logical NES-sized view, displayed at a clean 2x integer scale.
view_enabled = true;
view_visible[0] = true;
view_xview[0] = 0;
view_yview[0] = 0;
view_wview[0] = 256;
view_hview[0] = 240;
view_wport[0] = 512;
view_hport[0] = 480;
view_object[0] = noone;
view_hborder[0] = 0;
view_vborder[0] = 0;
view_hspeed[0] = -1;
view_vspeed[0] = -1;

// Draw the HUD in front of gameplay objects. Draw Begin still renders the world behind them.
depth = -10000;

// Player start (top-left position, feet on the y=208 ground line).
p = instance_create(40, 192, obj_mario);

// SMB1-inspired enemies along the main route. 0 = Goomba, 1 = Koopa.
scr_w1_spawn_enemy(352, 192, 0);
scr_w1_spawn_enemy(560, 192, 1);
scr_w1_spawn_enemy(800, 192, 0);
scr_w1_spawn_enemy(1040, 192, 0);
scr_w1_spawn_enemy(1216, 192, 0);
scr_w1_spawn_enemy(1360, 192, 1);
scr_w1_spawn_enemy(1568, 192, 0);
scr_w1_spawn_enemy(1808, 192, 1);
scr_w1_spawn_enemy(1984, 192, 0);
scr_w1_spawn_enemy(2208, 192, 0);
scr_w1_spawn_enemy(2528, 192, 1);
scr_w1_spawn_enemy(2704, 192, 0);
scr_w1_spawn_enemy(3040, 192, 0);
