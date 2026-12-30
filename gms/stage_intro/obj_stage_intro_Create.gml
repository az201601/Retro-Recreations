/// obj_stage_intro - Create Event
/// Scene 1 intro, measured from the first city-cutscene frame.
/// That frame is character-select A+139; the text starts at intro frame 542.

texture_set_interpolation(false);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

// All timing tables below are NES frames, not seconds.
room_speed = 60;
intro_timer = 0;
intro_first_step = true;
intro_complete = false;

// Each cutscene PNG is one 2048x1920 image containing 64 frames in an 8x8
// grid. Keeping the sprite IDs in arrays lets Draw select a sheet without
// dynamic asset names; Draw selects cells with source offsets.
CITY_SHEETS[0] = spr_stage1_city_0;
CITY_SHEETS[1] = spr_stage1_city_1;
CITY_SHEETS[2] = spr_stage1_city_2;
CITY_SHEETS[3] = spr_stage1_city_3;
ROOFTOP_SHEETS[0] = spr_stage1_rooftop_0;
ROOFTOP_SHEETS[1] = spr_stage1_rooftop_1;
ROOFTOP_SHEETS[2] = spr_stage1_rooftop_2;
ROOFTOP_SHEETS[3] = spr_stage1_rooftop_3;

// The font atlas has one 8x8 cell per character and three color rows:
// dark gray, light gray, then white. The leading space is intentional.
FONT_CHARS = " !1ACEFGILNOPRSTUW";

INTRO_TEXT[0] = "SCENE 1";
INTRO_TEXT[1] = "FIRE! WE GOTTA GET";
INTRO_TEXT[2] = "APRIL OUT !!";
INTRO_TEXT_START[0] = 0;
INTRO_TEXT_START[1] = 7;
INTRO_TEXT_START[2] = 25;
INTRO_TEXT_LENGTH[0] = 7;
INTRO_TEXT_LENGTH[1] = 18;
INTRO_TEXT_LENGTH[2] = 12;
INTRO_TEXT_X[0] = 96;
INTRO_TEXT_X[1] = 16;
INTRO_TEXT_X[2] = 128;
INTRO_TEXT_Y[0] = 80;
INTRO_TEXT_Y[1] = 104;
INTRO_TEXT_Y[2] = 128;

// Character onset frames relative to the first text frame (intro frame 542).
// These are the measured ROM timings, including the slightly longer gaps.
// Space cells use the next visible onset; their atlas cells are blank.
INTRO_ONSET[0] = 0;   // S
INTRO_ONSET[1] = 2;   // C
INTRO_ONSET[2] = 4;   // E
INTRO_ONSET[3] = 6;   // N
INTRO_ONSET[4] = 9;   // E
INTRO_ONSET[5] = 11;  // space
INTRO_ONSET[6] = 11;  // 1
INTRO_ONSET[7] = 13;  // F
INTRO_ONSET[8] = 15;  // I
INTRO_ONSET[9] = 18;  // R
INTRO_ONSET[10] = 20; // E
INTRO_ONSET[11] = 22; // !
INTRO_ONSET[12] = 24; // space
INTRO_ONSET[13] = 24; // W
INTRO_ONSET[14] = 27; // E
INTRO_ONSET[15] = 29; // space
INTRO_ONSET[16] = 29; // G
INTRO_ONSET[17] = 31; // O
INTRO_ONSET[18] = 33; // T
INTRO_ONSET[19] = 36; // T
INTRO_ONSET[20] = 38; // A
INTRO_ONSET[21] = 40; // space
INTRO_ONSET[22] = 40; // G
INTRO_ONSET[23] = 42; // E
INTRO_ONSET[24] = 45; // T
INTRO_ONSET[25] = 47; // A
INTRO_ONSET[26] = 49; // P
INTRO_ONSET[27] = 51; // R
INTRO_ONSET[28] = 54; // I
INTRO_ONSET[29] = 56; // L
INTRO_ONSET[30] = 58; // space
INTRO_ONSET[31] = 58; // O
INTRO_ONSET[32] = 60; // U
INTRO_ONSET[33] = 63; // T
INTRO_ONSET[34] = 65; // space
INTRO_ONSET[35] = 65; // !
INTRO_ONSET[36] = 67; // !

// Glyph indices into FONT_CHARS, in the same order as INTRO_TEXT and
// INTRO_ONSET. Keeping these explicit avoids depending on string searches in
// the Draw event; the blank cells are intentional spaces.
INTRO_GLYPH[0] = 14;  // S
INTRO_GLYPH[1] = 4;   // C
INTRO_GLYPH[2] = 5;   // E
INTRO_GLYPH[3] = 10;  // N
INTRO_GLYPH[4] = 5;   // E
INTRO_GLYPH[5] = 0;   // space
INTRO_GLYPH[6] = 2;   // 1
INTRO_GLYPH[7] = 6;   // F
INTRO_GLYPH[8] = 8;   // I
INTRO_GLYPH[9] = 13;  // R
INTRO_GLYPH[10] = 5;  // E
INTRO_GLYPH[11] = 1;  // !
INTRO_GLYPH[12] = 0;  // space
INTRO_GLYPH[13] = 17; // W
INTRO_GLYPH[14] = 5;  // E
INTRO_GLYPH[15] = 0;  // space
INTRO_GLYPH[16] = 7;  // G
INTRO_GLYPH[17] = 11; // O
INTRO_GLYPH[18] = 15; // T
INTRO_GLYPH[19] = 15; // T
INTRO_GLYPH[20] = 3;  // A
INTRO_GLYPH[21] = 0;  // space
INTRO_GLYPH[22] = 7;  // G
INTRO_GLYPH[23] = 5;  // E
INTRO_GLYPH[24] = 15; // T
INTRO_GLYPH[25] = 3;  // A
INTRO_GLYPH[26] = 12; // P
INTRO_GLYPH[27] = 13; // R
INTRO_GLYPH[28] = 8;  // I
INTRO_GLYPH[29] = 9;  // L
INTRO_GLYPH[30] = 0;  // space
INTRO_GLYPH[31] = 11; // O
INTRO_GLYPH[32] = 16; // U
INTRO_GLYPH[33] = 15; // T
INTRO_GLYPH[34] = 0;  // space
INTRO_GLYPH[35] = 1;  // !
INTRO_GLYPH[36] = 1;  // !

// Start audio only after all intro data is initialized. The WAV starts at
// intro frame 0 and includes the measured leading silence before the sound.
audio_play_sound(snd_stage1_intro, 100, false);
