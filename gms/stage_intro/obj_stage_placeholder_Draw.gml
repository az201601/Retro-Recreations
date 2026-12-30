/// obj_stage_placeholder - Draw Event
draw_set_halign(fa_center);
draw_set_valign(fa_top);
draw_text(128, 100, "STAGE 1");
draw_text(128, 120, "P1 TURTLE: " + string(global.p1_turtle));
if (global.player_count == 2) {
    draw_text(128, 140, "P2 TURTLE: " + string(global.p2_turtle));
}
draw_text(128, 180, "(Stage intro - next milestone)");
draw_text(128, 200, "ESC / BACKSPACE: return to title");
