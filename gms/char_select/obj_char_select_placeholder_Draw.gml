/// obj_char_select_placeholder - Draw Event
draw_set_halign(fa_center);
draw_set_valign(fa_top);
draw_text(128, 8, "SELECT YOUR TURTLE");
draw_text(128, 40, "PLAYERS: " + string(global.player_count));
draw_text(128, 120, "(Character select - next milestone)");
draw_text(128, 140, "ESC / BACKSPACE: return to title");
