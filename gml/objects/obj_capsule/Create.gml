/// obj_capsule — Create Event (Depth = -14, Visible = true)
// Spawned automatically by scr_spawn_capsule() — do NOT place in rm_stage1.

depth = -14; // In front of foreground green trees (obj_fg_trees is at depth -8)
image_speed = 0;

is_blue = false;
anim_timer = 6; // PRG $ADF1: 6 frames per subimage (cycles 0 -> 1 -> 2)
frame_idx = 0;
