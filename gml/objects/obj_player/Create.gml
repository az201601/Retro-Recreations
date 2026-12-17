/// obj_player — Create Event (Depth = 0, Visible = true)

var i;
depth = 0; // Behind green trees (obj_fg_trees is at depth -8)
alive = true;
bank_frame = 0; // 0=neutral, 1=down, 2=up
tilt_dir = 0;
tilt_timer = 8;
fire_cd = 0;
death_timer = 0;
opt_frame = 0;
shield_frame = 0;

// Initialize 24-slot circular Option history to spawn position
trail_head = 0;
for (i = 0; i < 24; i += 1)
{
    trail_x[i] = x;
    trail_y[i] = y;
}
opt_x[0] = x; opt_y[0] = y;
opt_x[1] = x; opt_y[1] = y;
