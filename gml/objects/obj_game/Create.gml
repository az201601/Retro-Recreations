/// obj_game — Create Event (set object Depth = 100 in GMS 1.4, Visible = true)
// Place one instance of obj_game in rm_stage1 (256x240, room_speed = 60).

depth = 100;

// Crisp nearest-neighbor scaling & 256x240 native NES surface/GUI
texture_set_interpolation(false);
surface_resize(application_surface, 256, 240);
display_set_gui_size(256, 240);

// Configure 256x240 view -> 768x720 window (3x; press F1 in-game to cycle 1x..4x)
view_enabled = true;
view_visible[0] = true;
view_xview[0] = 0;
view_yview[0] = 0;
view_wview[0] = 256;
view_hview[0] = 240;
view_xport[0] = 0;
view_yport[0] = 0;
view_wport[0] = 768;
view_hport[0] = 720;
window_set_size(768, 720);

// Initialize constants, ROM sprite origins, and Stage 1 state
scr_constants();
scr_apply_sprite_offsets();
scr_init_game();
