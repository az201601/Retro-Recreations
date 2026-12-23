/// scr_w1_draw_hill(x, ground_y, pixel_width, pixel_height)
/// Layered green hill using 8px horizontal steps.

var x, base_y, width_px, height_px, rows, row, span, left, top_y;
x = argument0;
base_y = argument1;
width_px = argument2;
height_px = argument3;
rows = floor(height_px / 8);
for (row = 0; row < rows; row += 1) {
    span = floor(width_px * (rows - row) / rows);
    left = x + floor((width_px - span) / 2);
    top_y = base_y - (row + 1) * 8;
    draw_set_color(make_color_rgb(0, 80, 0));
    draw_rectangle(left, top_y, left + span - 1, top_y + 7, false);
    if (span > 8) {
        draw_set_color(make_color_rgb(0, 170, 0));
        draw_rectangle(left + 2, top_y + 1, left + span - 3, top_y + 6, false);
        draw_set_color(make_color_rgb(130, 211, 16));
        draw_rectangle(left + 3, top_y + 1, left + floor(span / 2) - 1, top_y + 2, false);
    }
}
