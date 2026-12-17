/// obj_big_core — Draw Event (depth = 0)
// Matches NES Big Core 3-part OAM stack: hull at (x, y-20), inner core at (x, y),
// and destructible barrier stack at (x, y) while barrier_dmg < 6.

var bx, by, core_frame;
bx = floor(x);
by = floor(y);

if (dying)
{
    exit; // Replaced by boss explosion sequence (spr_exp_boss)
}

// 1. Outer hull
draw_sprite(spr_big_core_hull, 0, bx, by - 20);

// 2. Inner core: 0=cyan (states 1..4), 1=red (state 0 invuln or state 5 warning)
if (core_state >= 1 && core_state <= 4) core_frame = 0;
else core_frame = 1;
draw_sprite(spr_big_core_core, core_frame, bx, by);

// 3. Destructible barrier layers (frames 0..5)
if (barrier_dmg >= 0 && barrier_dmg < 6)
{
    draw_sprite(spr_big_core_barriers, barrier_dmg, bx, by);
}
