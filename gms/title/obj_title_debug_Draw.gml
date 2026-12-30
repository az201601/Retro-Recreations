/// obj_title - Draw Event (DIAGNOSTIC VERSION)
/// Temporarily replace obj_title's Draw event with this to find the black screen.
/// If you see the red border and text below, obj_title's Draw event IS running
/// and the sprites/colours are being drawn; the problem is then the view/window
/// or the room being run. If you see nothing at all, the object is not in the
/// active room or its Draw event is not attached.

// 1) Make the normal title art draw
draw_sprite(spr_title_logo, 0, LOGO_X, LOGO_Y);
draw_sprite(spr_title_menu_1turtle,  0, MENU1_X, MENU1_Y);
draw_sprite(spr_title_menu_2turtles, 0, MENU2_X, MENU2_Y);
if (menu_index == 0) {
    draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_1P);
} else {
    draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_2P);
}

// 2) Bright red diagnostic frame (drawn in screen-space so it is easy to spot)
draw_set_color(c_red);
draw_rectangle(2, 2, 253, 237, true);
draw_set_color(c_white);

// 3) On-screen diagnostics
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_text(6, 4, "TITLE DRAW OK");
draw_text(6, 16, "room: " + string(room_width) + "x" + string(room_height));
draw_text(6, 28, "views: " + string(view_enabled) +
                 " vis0=" + string(view_visible[0]));
draw_text(6, 40, "v0: " + string(view_wview[0]) + "x" + string(view_hview[0]) +
                 " port: " + string(view_wport[0]) + "x" + string(view_hport[0]));
draw_text(6, 52, "app: " + string(application_width) + "x" + string(application_height));

// 4) Also print to the Output / Compile window
show_debug_message("TITLE DRAW OK room=" + string(room_width) + "x" + string(room_height) +
                   " view_enabled=" + string(view_enabled) +
                   " view_visible0=" + string(view_visible[0]) +
                   " v0=" + string(view_wview[0]) + "x" + string(view_hview[0]) +
                   " port0=" + string(view_wport[0]) + "x" + string(view_hport[0]) +
                   " app=" + string(application_width) + "x" + string(application_height));
