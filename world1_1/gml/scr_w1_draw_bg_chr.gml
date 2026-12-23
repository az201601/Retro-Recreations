/// scr_w1_draw_bg_chr(tile_id, x, y, palette_id)
/// Draw one authentic 8x8 background CHR tile from the imported ROM palette strips.

var tile_id, x, y, palette_id;
tile_id = argument0;
x = argument1;
y = argument2;
palette_id = argument3;

draw_set_color(c_white);
if (palette_id == 0) {
    draw_sprite(spr_w1_bg_pal0, tile_id, x, y);
} else if (palette_id == 1) {
    draw_sprite(spr_w1_bg_pal1, tile_id, x, y);
} else if (palette_id == 2) {
    draw_sprite(spr_w1_bg_pal2, tile_id, x, y);
} else if (palette_id == 3) {
    draw_sprite(spr_w1_bg_pal3, tile_id, x, y);
}
