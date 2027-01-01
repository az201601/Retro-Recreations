/// obj_stage1_enemy - Draw Event

var frame;
var sheet;
var phase;

if (!active || state == 5) {
    exit;
}

// Atlas order: walk_0, walk_1, walk_2, jump_0, jump_1, attack_0,
// attack_1, hurt, death_0, death_1, death_2, death_3.
frame = 0;
if (state == 0) {
    if (walk_timer > 0) {
        phase = ((walk_timer - 1) div walk_phase_length) mod 4;
        if (phase == 1 || phase == 3) {
            frame = 1;
        } else if (phase == 2) {
            frame = 2;
        }
    }
} else if (state == 1) {
    if (state_timer < 15) {
        frame = 3;
    } else {
        frame = 4;
    }
} else if (state == 2) {
    if (state_timer < 9) {
        frame = 5;
    } else {
        frame = 6;
    }
} else if (state == 3) {
    frame = 7;
} else if (state == 4) {
    if (state_timer < 58) {
        frame = 8;
    } else if (state_timer < 64) {
        frame = 9;
    } else if (state_timer < 70) {
        frame = 10;
    } else {
        frame = 11;
    }
}

if (facing > 0) {
    sheet = spr_stage1_enemy_right;
} else {
    sheet = spr_stage1_enemy_left;
}

draw_sprite_part(sheet, 0,
                 frame * atlas_cell_width, 0,
                 atlas_cell_width, atlas_cell_height,
                 x - atlas_anchor_x, y - atlas_anchor_y);
