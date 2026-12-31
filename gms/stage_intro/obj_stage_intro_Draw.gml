/// obj_stage_intro - Draw Event

var roof_frame;
var local_frame;
var sheet;
var text_timer;
var line;
var char_index;
var text_index;
var onset;
var age;
var shade;
var ch;
var glyph;
var font_frames;
var font_width;
var font_height;
var font_chars;

// Clear explicitly so the measured black intervals do not depend on a room
// background image or on a previous object's drawing.
draw_clear(c_black);

// City shot: intro frames 0-246 (247 frames). Each PNG is imported as one
// 2048x1920 image, so select a 256x240 cell explicitly instead of relying on
// GMS sub-image import settings.
if (intro_timer < 247) {
    sheet = intro_timer div 64;
    local_frame = intro_timer mod 64;
    draw_sprite_part(CITY_SHEETS[sheet], 0,
                     (local_frame mod 8) * 256, (local_frame div 8) * 240,
                     256, 240, 0, 0);
}
// Four black frames: 247-250.
// Rooftop shot: intro frames 251-502 (252 frames).
else if (intro_timer < 503) {
    roof_frame = intro_timer - 251;
    sheet = roof_frame div 64;
    local_frame = roof_frame mod 64;
    draw_sprite_part(ROOFTOP_SHEETS[sheet], 0,
                     (local_frame mod 8) * 256, (local_frame div 8) * 240,
                     256, 240, 0, 0);
}
// Thirty-nine black frames: 503-541.
// Text and its fade: intro frames 542-749.
else if (intro_timer < 750) {
    text_timer = intro_timer - 542;
    font_frames = sprite_get_number(spr_stage1_font);
    font_width = sprite_get_width(spr_stage1_font);
    font_height = sprite_get_height(spr_stage1_font);
    // Local constant keeps Draw compatible with the earlier Create event,
    // which did not contain the additional glyph table.
    font_chars = " !1ACEFGILNOPRSTUW";

    for (line = 0; line < 3; line += 1) {
        for (char_index = 0; char_index < INTRO_TEXT_LENGTH[line]; char_index += 1) {
            text_index = INTRO_TEXT_START[line] + char_index;
            onset = INTRO_ONSET[text_index];
            age = text_timer - onset;

            if (age >= 0) {
                // Each newly typed glyph has three dark-gray frames,
                // three light-gray frames, then remains white.
                shade = 2;
                if (age < 3) {
                    shade = 0;
                } else if (age < 6) {
                    shade = 1;
                }

                // The completed text fades out as a whole:
                // light gray at 730-739, dark gray at 740-749.
                if (intro_timer >= 730 && intro_timer < 740) {
                    shade = 1;
                } else if (intro_timer >= 740 && intro_timer < 750) {
                    shade = 0;
                }

                ch = string_char_at(INTRO_TEXT[line], char_index + 1);
                glyph = string_pos(font_chars, ch) - 1;
                if (glyph >= 0) {
                    // The recommended import is one 144x24 image. Also accept
                    // common GMS strip layouts so an import setting cannot
                    // silently turn the whole typewriter phase black.
                    if (font_frames == 1 && font_width == 144 && font_height == 24) {
                        draw_sprite_part(spr_stage1_font, 0,
                                         glyph * 8, shade * 8, 8, 8,
                                         INTRO_TEXT_X[line] + char_index * 8,
                                         INTRO_TEXT_Y[line]);
                    } else if (font_frames == 54 && font_width == 8 && font_height == 8) {
                        // 18 columns x 3 shade rows, row-major sub-images.
                        draw_sprite(spr_stage1_font, shade * 18 + glyph,
                                    INTRO_TEXT_X[line] + char_index * 8,
                                    INTRO_TEXT_Y[line]);
                    } else if (font_frames == 18 && font_width == 8 && font_height == 24) {
                        // One 8x24 column per character.
                        draw_sprite_part(spr_stage1_font, glyph, 0, shade * 8,
                                         8, 8,
                                         INTRO_TEXT_X[line] + char_index * 8,
                                         INTRO_TEXT_Y[line]);
                    } else if (font_frames == 3 && font_width == 144 && font_height == 8) {
                        // One 144x8 row per shade.
                        draw_sprite_part(spr_stage1_font, shade, glyph * 8, 0,
                                         8, 8,
                                         INTRO_TEXT_X[line] + char_index * 8,
                                         INTRO_TEXT_Y[line]);
                    } else {
                        // Last-resort visible fallback for an unrecognized
                        // import layout; normal imports use the NES glyphs above.
                        if (shade == 0) {
                            draw_set_color(make_color_rgb(116, 116, 116));
                        } else if (shade == 1) {
                            draw_set_color(make_color_rgb(188, 188, 188));
                        } else {
                            draw_set_color(c_white);
                        }
                        draw_text(INTRO_TEXT_X[line] + char_index * 8,
                                  INTRO_TEXT_Y[line], ch);
                        draw_set_color(c_white);
                    }
                }
            }
        }
    }
}
// Sixty-nine black frames: 750-818. Gameplay starts at 819 in the ROM;
// this object intentionally remains black until the gameplay room exists.
