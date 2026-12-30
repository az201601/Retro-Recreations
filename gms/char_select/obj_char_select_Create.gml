/// obj_char_select - Create Event
/// TMNT II: The Arcade Game (NES) - "SELECT YOUR TURTLE" screen
/// Room is 256x240 (native NES resolution), displayed at 3x integer scale.

// Keep the crisp NES pixels (GMS 1.4)
texture_set_interpolation(false);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Turtle order (row-major): 0=Leonardo, 1=Michelangelo,
// 2=Donatello, 3=Raphael
// Box top-left positions (gold frames are 80x80, portraits 64x64 inside)
BOX_X[0] = 40;  BOX_Y[0] = 40;    // Leonardo
BOX_X[1] = 136; BOX_Y[1] = 40;    // Michelangelo
BOX_X[2] = 40;  BOX_Y[2] = 136;   // Donatello
BOX_X[3] = 136; BOX_Y[3] = 136;   // Raphael

// Selections: P1 starts on Leonardo, P2 (2P mode) starts on Michelangelo
sel1 = 0;
sel2 = 1;
p1_locked = false;
p2_locked = false;

// Chosen turtles (carried into gameplay)
global.p1_turtle = 0;
global.p2_turtle = 1;

// Badge blink: 18 frames on, 18 frames off (36-frame cycle)
blink_timer = 0;

// Confirm transition: once the final turtle is locked, the portrait
// blanks and we wait this many steps before leaving the room
confirm_timer = -1;

// Character-select music (tick "Loop" in the sound's properties)
sound_play(bgm_char_select);
