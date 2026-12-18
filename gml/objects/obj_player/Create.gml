/// obj_player — Create Event (Depth = 0, Visible = true)
// Spawned automatically by scr_init_game() at (80, 96) — do NOT place in rm_stage1.

depth = 0; // Behind green foreground trees (obj_fg_trees is at depth -8)
image_speed = 0;

alive = true;
death_timer = 0;
bank_frame = 0; // 0 = neutral, 1 = bank down, 2 = bank up
tilt_dir = 0;
tilt_timer = global.PL_TILT_FRAMES;
