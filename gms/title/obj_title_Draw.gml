/// obj_title - Draw Event
/// All sprites have origin (0,0) and are drawn at their exact NES coordinates.

// Room background colour is black (no background image needed).
// The ULTRA Games logo and "(C) KONAMI 1990" are deliberately absent.

draw_sprite(spr_title_logo, 0, LOGO_X, LOGO_Y);

draw_sprite(spr_title_menu_1turtle,  0, MENU1_X, MENU1_Y);
draw_sprite(spr_title_menu_2turtles, 0, MENU2_X, MENU2_Y);

if (menu_index == 0) {
    draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_1P);
} else {
    draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_2P);
}
