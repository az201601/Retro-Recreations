/// scr_draw_title_text(text, x, y)
/// Draws text using the SMB 8x8 pixel font (spr_title_font).
/// Glyphs not yet extracted print as a blank 8px gap; complete font.json
/// (and spr_title_font) to fill them in. One glyph = 8x8, monospace.
var s, i, ch, sub, fx;
s = argument0;
fx = argument1;
for (i = 1; i <= string_length(s); i += 1) {
    ch = ord(string_char_at(s, i));
    sub = title_fontsub[ch];
    if (sub >= 0) {
        draw_sprite(spr_title_font, sub, fx, argument2);
    }
    fx += 8;
}
