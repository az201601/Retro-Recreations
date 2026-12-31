/// obj_stage1_player - Draw Event

var spr;
var marker_color;

if (!active) {
    exit;
}

if (turtle_index == 0) {
    spr = spr_char_select_leo;
} else if (turtle_index == 1) {
    spr = spr_char_select_mikey;
} else if (turtle_index == 2) {
    spr = spr_char_select_donnie;
} else {
    spr = spr_char_select_raph;
}

// Existing 64x64 portraits are scaled to the prototype's 24x24 player box.
draw_sprite_ext(spr, 0, x, y, 0.375, 0.375, 0, c_white, 1);

if (player_index == 1) {
    marker_color = make_color_rgb(252, 252, 0);
} else {
    marker_color = make_color_rgb(0, 252, 252);
}
draw_set_color(marker_color);
draw_rectangle(x + 2, y + 22, x + 21, y + 24, true);
draw_set_color(c_white);
draw_text(x + 4, y - 10, "P" + string(player_index));
