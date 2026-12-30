/// obj_char_select - Draw Event
/// All sprites have origin (0,0) and are drawn at their exact NES coordinates.
/// Room background colour is black (no background image needed).

// Measured from the final A press: the selected portrait is visible on
// frames 0-2, hidden on 3-18, then alternates 17-frame visible/hidden
// phases. In 2P mode both locked selections use this same schedule.
var hide_selected = (confirm_timer >= 3 && confirm_timer <= 18) ||
                    (confirm_timer >= 36 && confirm_timer <= 52) ||
                    (confirm_timer >= 70 && confirm_timer <= 86) ||
                    (confirm_timer >= 104 && confirm_timer <= 120);

// Frames 133-138 are a separate whole-screen blackout. Frame 139 enters
// the intro cutscene, so do not draw any character-select elements here.
if (confirm_timer < 133) {
    draw_sprite(spr_char_select_header, 0, 56, 25);

    var i;
    for (i = 0; i < 4; i += 1) {
        var bx = BOX_X[i];
        var by = BOX_Y[i];
        draw_sprite(spr_char_select_frame, 0, bx, by);

        // Colored portrait if this turtle is highlighted or locked
        var colored = false;
        if (i == sel1) {
            colored = true;
        }
        if (global.player_count == 2 && i == sel2) {
            colored = true;
        }

        // Only the chosen portrait(s) blank during the flash phases.
        // The frame, header, and unselected portraits remain drawn.
        var blanked = false;
        if (hide_selected && (i == sel1 || (global.player_count == 2 && i == sel2))) {
            blanked = true;
        }

        if (!blanked) {
            var spr;
            if (colored) {
                if (i == 0) spr = spr_char_select_leo;
                else if (i == 1) spr = spr_char_select_mikey;
                else if (i == 2) spr = spr_char_select_donnie;
                else spr = spr_char_select_raph;
            } else {
                if (i == 0) spr = spr_char_select_leo_gray;
                else if (i == 1) spr = spr_char_select_mikey_gray;
                else if (i == 2) spr = spr_char_select_donnie_gray;
                else spr = spr_char_select_raph_gray;
            }
            draw_sprite(spr, 0, bx + 8, by + 8);
        }
    }

    // Blinking 1P / 2P badges (18 frames on, 18 off).
    // Both tight 24x25 sprites use the same (box_x, box_y - 6) origin.
    if ((blink_timer mod 36) < 18) {
        draw_sprite(spr_char_select_badge_1p, 0, BOX_X[sel1], BOX_Y[sel1] - 6);
        if (global.player_count == 2) {
            draw_sprite(spr_char_select_badge_2p, 0, BOX_X[sel2], BOX_Y[sel2] - 6);
        }
    }
}
