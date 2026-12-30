/// obj_title - Draw Event
/// All sprites have origin (0,0) and are drawn at their exact NES coordinates.

// Room background colour is black (no background image needed).
// The ULTRA Games logo and "(C) KONAMI 1990" are deliberately absent.

// Frames 130-138 are black in the ROM; character select starts at 139.
if (confirm_timer < 130) {
    draw_sprite(spr_title_logo, 0, LOGO_X, LOGO_Y);

    // After START, the selected row is solid for 4 frames, then blinks
    // for 8 frames off / 8 frames on. The cursor never blinks.
    var hide_selected = false;
    if (confirm_timer >= 4 && confirm_timer < 130) {
        var phase = confirm_timer mod 16;
        hide_selected = (phase >= 4 && phase < 12);
    }

    if (menu_index == 0) {
        if (!hide_selected) {
            draw_sprite(spr_title_menu_1turtle, 0, MENU1_X, MENU1_Y);
        }
        draw_sprite(spr_title_menu_2turtles, 0, MENU2_X, MENU2_Y);
    } else {
        draw_sprite(spr_title_menu_1turtle, 0, MENU1_X, MENU1_Y);
        if (!hide_selected) {
            draw_sprite(spr_title_menu_2turtles, 0, MENU2_X, MENU2_Y);
        }
    }

    if (menu_index == 0) {
        draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_1P);
    } else {
        draw_sprite(spr_title_cursor, 0, CURSOR_X, CURSOR_Y_2P);
    }
}
