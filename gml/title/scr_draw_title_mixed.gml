/// scr_draw_title_mixed(text, x, y)
/// Draws the title subtitle mixing the SMB 8x8 Latin font (spr_title_font)
/// and the 16x16 CJK font (spr_cjk_font) for 忐 忑 的 心. Both are white ink
/// on transparent at the native NES pixel scale.
///   - ASCII (and spaces) are 8px wide, top-aligned in an 8x8 cell.
///   - CJK glyphs are 16px wide; they are bottom-aligned to the Latin baseline
///     (drawn 8px higher) so "BY 忐忑的心 202301" sits on one line.
/// Unknown glyphs advance without drawing.
var s, i, ch, fx, len, code, sub;
s = argument0;
fx = argument1;
len = string_length(s);
for (i = 1; i <= len; i += 1) {
    ch = string_char_at(s, i);
    if (ch == " ") { fx += 8; continue; }

    // CJK glyphs (16x16), compared by literal character
    if (ch == "忐") { draw_sprite(spr_cjk_font, 0, fx, argument2 - 8); fx += 16; continue; }
    if (ch == "忑") { draw_sprite(spr_cjk_font, 1, fx, argument2 - 8); fx += 16; continue; }
    if (ch == "的") { draw_sprite(spr_cjk_font, 2, fx, argument2 - 8); fx += 16; continue; }
    if (ch == "心") { draw_sprite(spr_cjk_font, 3, fx, argument2 - 8); fx += 16; continue; }

    // Latin via fontsub
    code = ord(ch);
    sub = title_fontsub[code];
    if (sub >= 0) {
        draw_sprite(spr_title_font, sub, fx, argument2);
        fx += 8;
    } else {
        fx += 8;
    }
}
