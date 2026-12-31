/// obj_stage1_player - Draw Event

var frame;
var sheet;

if (!active) {
    exit;
}

// Atlas frame indices:
// 0 idle, 1-3 walk, 4-7 jump, 8-10 attack.
frame = 0;
if (action == 1) {
    if (jump_timer <= 12) {
        frame = 4;
    } else if (jump_timer <= 25) {
        frame = 5;
    } else if (jump_timer <= 39) {
        frame = 6;
    } else {
        frame = 7;
    }
} else if (action == 2) {
    if (attack_timer < 4) {
        frame = 0;
    } else if (attack_timer < 7) {
        frame = 8;
    } else if (attack_timer < 11) {
        frame = 9;
    } else {
        frame = 10;
    }
} else if (walk_timer > 0) {
    frame = 1 + ((walk_timer div 4) mod 3);
}

if (facing < 0) {
    sheet = spr_stage1_leo_left;
} else {
    sheet = spr_stage1_leo_right;
}

// Both atlases are one 880x80 transparent image imported as a single sprite.
// Sampling the cell explicitly avoids depending on GMS sub-image settings.
draw_sprite_part(sheet, 0,
                 frame * atlas_cell_width, 0,
                 atlas_cell_width, atlas_cell_height,
                 x - atlas_anchor_x, y - atlas_anchor_y);
