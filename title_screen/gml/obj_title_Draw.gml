/// obj_title - Draw event (GameMaker Studio 1.4.1760)
/// All sprites must have their origin set to Top Left (0, 0).
/// Drawing order below was verified in Python to match FCEUX (NES emulator) pixel-for-pixel.

if (phase == 0) {
    // --- Normal title screen ---
    draw_sprite(spr_bg_title, 0, 0, 0);                       // Sky, board, HUD, menu, TOP-000000, hills, ground (copyright removed)
    draw_sprite(spr_coin, coin_sub, 88, 24);                  // Animated shimmering coin icon (subimages 0..2)
    draw_sprite(spr_mario_stand, 0, 40, 193);                 // Standing Mario on hill (16x16 at x=40, y=193)
    draw_sprite(spr_cursor, 0, 72, 144 + 16 * menu_index);    // Mushroom cursor: (72,144) for 1P or (72,160) for 2P
    draw_sprite(spr_title_edition, 0, 135, 49);               // "Kiwi Edition" in logo peach + shadow, right of SUPER
    draw_sprite(spr_title_credit, 0, 13, 123);                // "A Fan Project by KiwiTasticStreamer" in white

} else if (sk <= 2) {
    // --- NES k=1..3 (sk=0..2): hold title briefly ---
    // k=1 (sk=0) keeps Mario; NES hides standing Mario on k=2..3 (sk=1..2).
    draw_sprite(spr_bg_title, 0, 0, 0);
    draw_sprite(spr_coin, coin_sub, 88, 24);
    if (sk == 0) {
        draw_sprite(spr_mario_stand, 0, 40, 193);
    }
    draw_sprite(spr_cursor, 0, 72, 144 + 16 * menu_index);
    draw_sprite(spr_title_edition, 0, 135, 49);
    draw_sprite(spr_title_credit, 0, 13, 123);

} else if (sk == 3) {
    // --- NES k=4 (sk=3): 1 frame of solid NES sky blue (palette $22 = RGB 93,150,255) ---
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(93, 150, 255));
    draw_rectangle(0, 0, 256, 240, false);
    draw_set_color(c_white);

} else if (sk <= 8) {
    // --- NES k=5..9 (sk=4..8): 5 frames of solid black ($0F = RGB 0,0,0) ---
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(0, 0, 0));
    draw_rectangle(0, 0, 256, 240, false);
    draw_set_color(c_white);

} else {
    // --- NES k=10..145 (sk=9..144): WORLD 1-1 lives card for 136 frames (2.27s at 60fps) ---
    // Identical for 1P and 2P on NES. Background is solid black, no title board/hills/ground/TOP-.
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(0, 0, 0));
    draw_rectangle(0, 0, 256, 240, false);
    draw_set_color(c_white);

    // HUD row 1 (y=16) and row 2 (y=24) at exact NES positions, drawn with spr_smb_font so
    // background stays black (unlike spr_bg_title which has blue sky):
    scr_draw_smb_text("MARIO", 24, 16);
    scr_draw_smb_text("000000", 24, 24);
    draw_sprite(spr_coin, 3, 88, 24);        // Card static coin icon (subimage 3, includes authentic NES rim)
    draw_sprite(spr_smb_font, 63, 96, 24);   // Multiplication sign glyph (subimage 63 = tile 0x29)
    scr_draw_smb_text("00", 104, 24);
    scr_draw_smb_text("WORLD", 144, 16);
    scr_draw_smb_text("1-1", 152, 24);
    scr_draw_smb_text("TIME", 200, 16);      // TIME label only (TIME digits are blank on the card)

    // Center WORLD 1-1 banner: W(88), O(96), R(104), L(112), D(120), space(128), 1(136), -(144), 1(152) on y=80
    scr_draw_smb_text("WORLD 1-1", 88, 80);

    // Mario lives icon + "x 3" (same x/y positions as NES; 1P and 2P both show 3 on start)
    draw_sprite(spr_mario_stand, 0, 96, 105);
    draw_sprite(spr_smb_font, 63, 120, 112); // Multiplication sign (subimage 63)
    scr_draw_smb_text("3", 144, 112);        // Lives count = 3
}
