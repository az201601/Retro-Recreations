/// obj_stage1_test - Draw Event

var fire_phase;

draw_clear(c_black);

// Import the three 256x240 PNGs as separate sprites with origin (0,0) and
// transparency disabled. Their HUD and room pixels are identical; only the
// foreground fire changes.
fire_phase = (global.stage1_fire_tick div 8) mod 3;
if (fire_phase == 0) {
    draw_sprite(bg_stage1_screen1_0, 0, 0, 0);
} else if (fire_phase == 1) {
    draw_sprite(bg_stage1_screen1_1, 0, 0, 0);
} else {
    draw_sprite(bg_stage1_screen1_2, 0, 0, 0);
}
