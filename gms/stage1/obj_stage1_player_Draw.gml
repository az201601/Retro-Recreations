/// obj_stage1_player - Draw Event

var frame;
var sheet;
var walk_phase;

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
    // In the controlled continuous-walk capture, the visible pose is one
    // frame behind the RAM update. The first moving frame is idle; the
    // following eight-frame holds are
    // walk_0, walk_1, walk_2, walk_1, then repeat. This is a four-phase
    // cycle, not a three-pose repeat.
    if (walk_timer == 1) {
        frame = 0;
    } else {
        walk_phase = ((walk_timer - 2) div 8) mod 4;
        if (walk_phase == 0) {
            frame = 1;
        } else if (walk_phase == 2) {
            frame = 3;
        } else {
            frame = 2;
        }
    }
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
