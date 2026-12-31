/// obj_stage1_test - Draw Event

var platform_index;
var px;
var py;
var pw;

draw_clear(make_color_rgb(8, 8, 24));

// Simple NES-style sky bands and a readable single-screen layout.
draw_set_color(make_color_rgb(16, 24, 48));
draw_rectangle(0, 48, 255, 95, false);
draw_set_color(make_color_rgb(24, 32, 56));
draw_rectangle(0, 96, 255, 151, false);

for (platform_index = 0; platform_index < 4; platform_index += 1) {
    if (platform_index == 0) {
        px = 0;
        py = global.stage_ground_y;
        pw = room_width;
    } else if (platform_index == 1) {
        px = global.stage_platform_1_x;
        py = global.stage_platform_1_y;
        pw = global.stage_platform_1_w;
    } else if (platform_index == 2) {
        px = global.stage_platform_2_x;
        py = global.stage_platform_2_y;
        pw = global.stage_platform_2_w;
    } else {
        px = global.stage_platform_3_x;
        py = global.stage_platform_3_y;
        pw = global.stage_platform_3_w;
    }

    if (platform_index == 0) {
        draw_set_color(make_color_rgb(50, 70, 60));
        draw_rectangle(px, py, px + pw - 1, room_height - 1, false);
        draw_set_color(make_color_rgb(100, 130, 100));
        draw_rectangle(px, py, px + pw - 1, py, false);
    } else {
        draw_set_color(make_color_rgb(80, 90, 100));
        draw_rectangle(px, py, px + pw - 1, py + 5, false);
        draw_set_color(make_color_rgb(140, 150, 160));
        draw_rectangle(px, py, px + pw - 1, py, false);
    }
}

draw_set_color(c_white);
draw_text(8, 6, "SCENE 1 - MOVEMENT TEST");
draw_text(8, 20, "P1: ARROWS + Z/X");
draw_text(8, 32, "P2: A/D + W/S");
draw_text(8, 44, "F1 MODE  F2 RESET");
draw_text(8, 56, "F3 P1  F4 P2");
draw_text(8, 228, "ESC: TITLE");
if (global.player_count == 2) {
    draw_text(208, 6, "2P");
} else {
    draw_text(208, 6, "1P");
}
