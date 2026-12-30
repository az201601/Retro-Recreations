/// obj_title - Create Event
/// TMNT II: The Arcade Game (NES) - Title Screen
/// Room is 256x240 (native NES resolution), displayed at 3x integer scale.

// Keep the crisp NES pixels (GMS 1.4)
texture_set_interpolation(false);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Player count carried into the next screen
global.player_count = 1;

// Selected menu row: 0 = 1 TURTLE, 1 = 2 TURTLES
menu_index = 0;

// NES confirmation timing, measured at 60.0988 Hz. -1 = idle; otherwise
// this counts frames since the initial START press.
confirm_timer = -1;

// Native NES pixel positions of the extracted title assets
LOGO_X       = 40;
LOGO_Y       = 63;
CURSOR_X     = 72;
CURSOR_Y_1P  = 174;
CURSOR_Y_2P  = 193;
MENU1_X      = 97;
MENU1_Y      = 177;
MENU2_X      = 96;
MENU2_Y      = 193;
