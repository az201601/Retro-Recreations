/// scr_init_game()
// Initializes or resets Stage 1 state (Step 1: scrolling playfield + foreground trees).

global.scroll_x = 0;
global.scroll_frozen = false;

// Ensure exactly one foreground tree overlay exists at depth = -8
with (obj_fg_trees)
{
    instance_destroy();
}
instance_create(0, 0, obj_fg_trees);
