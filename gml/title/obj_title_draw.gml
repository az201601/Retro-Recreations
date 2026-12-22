// obj_title: Draw event. Room and application surface are both 256 x 240.
// Texture interpolation OFF, integer scaling, so the 8x8 NES tiles stay crisp.
// Requires: spr_title_tiles (atlas_strip.png, 103 x 8x8 subimages),
//           spr_title_font (font_full_strip.png, 37 x 8x8 subimages: 0=space,1-26=A-Z,27-36=0-9),
//           spr_cjk_font   (cjk_font_strip.png, 4 x 16x16 subimages: 忐,忑,的,心),
//           scr_draw_title_text, scr_draw_title_mixed (provided).
draw_clear(make_color_rgb(93, 150, 255));   // exact extracted title backdrop blue

var r, c, idx, sub;
for (r = 0; r < title_h; r += 1) {
    // hide the original copyright band when requested
    if (!title_show_copyright && r >= title_copyright_rows[0] && r <= title_copyright_rows[1]) continue;
    for (c = 0; c < title_w; c += 1) {
        idx = r * title_w + c;
        sub = title_nt[idx];
        draw_sprite(spr_title_tiles, sub, c * 8, r * 8);
    }
}

// --- Added title text, in the original SMB 8x8 pixel font ------------------
// "REIMAGINED" renders fully from the complete font (A-Z + 0-9).
// Centered under the "SUPER MARIO BROS." logo.
scr_draw_title_text("REIMAGINED", 88, 128);

// --- Subtitle: "A FAN PROJECT BY 忐忑的心202301" ---------------------------
// Latin part uses the SMB font; 忐忑的心 uses the hand-authored 16x16 CJK
// pixel font (spr_cjk_font). One mixed line, bottom-aligned, centered (width 248).
scr_draw_title_mixed("A FAN PROJECT BY 忐忑的心202301", 4, 146);
