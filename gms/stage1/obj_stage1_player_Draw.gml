/// obj_stage1_player - Draw Event

var frame;
var sheet;
var walk_phase;
var cell_width;
var anchor_x;
var anchor_y;
var state_art;

if (!active) {
    exit;
}

// Original atlas frame indices:
// 0 idle, 1-3 walk, 4-7 jump, 8-10 normal attack.
// Moves atlas: 0 special ready, 1 special raised, 2 special extended,
// 3 special recovery, 4 kick ready, 5 jump kick.
frame = 0;
state_art = false;
cell_width = atlas_cell_width;
anchor_x = atlas_anchor_x;
anchor_y = atlas_anchor_y;

if (action == 3) {
    cell_width = moves_atlas_cell_width;
    anchor_x = moves_atlas_anchor_x;
    anchor_y = moves_atlas_anchor_y;
    if (special_timer == 0) {
        frame = 0;
    } else if (special_timer <= 7) {
        frame = 1;
    } else if (special_timer <= 14) {
        frame = 2;
    } else {
        frame = 3;
    }
} else if (action == 4) {
    cell_width = moves_atlas_cell_width;
    anchor_x = moves_atlas_anchor_x;
    anchor_y = moves_atlas_anchor_y;
    if (kick_timer == 0) {
        frame = 4;
    } else {
        frame = 5;
    }
} else if (action == 1) {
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
} else if (action == 5 || action == 6) {
    // Only left-facing hold/hit sources were validated. Do not invent a
    // right-facing state capture: right-facing hurt uses the original atlas.
    if (facing < 0) {
        state_art = true;
        if (action == 6) {
            frame = 2; // hit
        } else if (hurt_timer <= 4) {
            frame = 0; // hold_0
        } else {
            frame = 1; // hold_1
        }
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

if (state_art) {
    sheet = spr_stage1_leo_states_left;
} else if (action == 3 || action == 4) {
    if (facing < 0) {
        sheet = spr_stage1_leo_moves_left;
    } else {
        sheet = spr_stage1_leo_moves_right;
    }
} else {
    if (facing < 0) {
        sheet = spr_stage1_leo_left;
    } else {
        sheet = spr_stage1_leo_right;
    }
}

// Sample the appropriate atlas explicitly. The original cells retain their
// 80x80 size and (40,64) anchor; moves cells use 128x80 and (64,64).
draw_sprite_part(sheet, 0,
                 frame * cell_width, 0,
                 cell_width, atlas_cell_height,
                 x - anchor_x, y - anchor_y);
