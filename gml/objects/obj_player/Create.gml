/// obj_player — Create Event (Depth = 0, Visible = true)
// Spawned automatically by scr_init_checkpoint() at (80, 96) — do NOT place in rm_stage1.

var i;

depth = 0; // Behind green foreground trees (obj_fg_trees is at depth -8)
image_speed = 0;

alive = true;
death_timer = 0;
bank_frame = 0; // 0 = neutral, 1 = bank down, 2 = bank up
tilt_dir = 0;
tilt_timer = global.PL_TILT_FRAMES;

// Independent Option animation counters (PRG $A0C8-$A0DE: $0141,X ticks only once owned)
opt_anim[0] = 0;
opt_anim[1] = 0;
opt_frame[0] = 0;
opt_frame[1] = 0;
shield_frame = 0;

// Initialize 24-slot circular Option movement history at spawn position
trail_head = 0;
for (i = 0; i < global.OPT_TRAIL_LEN; i += 1)
{
    trail_x[i] = x;
    trail_y[i] = y;
}
opt_x[0] = x;
opt_y[0] = y;
opt_x[1] = x;
opt_y[1] = y;

// Per-emitter autofire cooldowns for primary slots A and B (0=ship, 1=opt1, 2=opt2)
for (i = 0; i < 3; i += 1)
{
    fire_cd_a[i] = 0;
    fire_cd_b[i] = 0;
}
