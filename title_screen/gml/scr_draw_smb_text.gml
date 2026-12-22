/// scr_draw_smb_text(text, x, y)
/// Draws ASCII text using spr_smb_font (64 subimages of 8x8, white on transparent).
///
/// Usage in Draw event:
///   scr_draw_smb_text("WORLD 1-1", 88, 80);
///
/// Layout model (authentic NES font tiles):
///   - Each character advances x by 8 pixels (fixed NES tile grid).
///   - Spaces (" ") draw nothing and just advance x by 8 pixels.
///   - Supported glyphs: '0'..'9', 'A'..'Z', 'a'..'z', and '-'.
///   - To draw the NES multiplication sign (tile 0x29), call explicitly with subimage 63:
///       draw_sprite(spr_smb_font, 63, x, y);
///     (Kept out of global.smb_charset on purpose so no non-ASCII character is stored in GML.)

var s, xx, yy, i, ch, idx;
s  = argument0;
xx = argument1;
yy = argument2;

if (!variable_global_exists("smb_charset")) {
    global.smb_charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-";
}

for (i = 1; i <= string_length(s); i += 1) {
    ch = string_char_at(s, i);
    if (ch != " ") {
        idx = string_pos(ch, global.smb_charset) - 1;   // 1-based string_pos -> 0-based subimage index
        if (idx >= 0) {
            draw_sprite(spr_smb_font, idx, xx, yy);
        }
    }
    xx += 8;
}
