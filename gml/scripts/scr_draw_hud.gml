/// scr_draw_hud()
// Draws the authentic NES Gradius bottom HUD (y = 209..239) onto the 256x240 GUI layer.
// Matches PRG $864E-$8730.

var i, bx, frame_i, gauge_spr, sc_str, hi_str, ch, lv;

// Solid black HUD backdrop (hides any sprite bleeding below sprite-0 split y=209)
draw_set_colour(c_black);
draw_rectangle(0, global.HUD_Y, global.SCREEN_W - 1, global.SCREEN_H - 1, false);
draw_set_colour(c_white);

// Row 1 (y = 212): Power-up bar OR "1P  GAME OVER" banner
if (global.gstate == global.GS_GAMEOVER)
{
    draw_sprite(spr_hud_gameover, 0, 72, 212);
}
else
{
    for (i = 0; i < 6; i += 1)
    {
        bx = 32 + i * 32;
        frame_i = i; // 0=SPEED UP,1=MISSILE,2=DOUBLE,3=LASER,4=OPTION,5=?,6=BLANK

        // Blank out maxed / already-owned slots (PRG $866A)
        if (i == 1 && global.has_missile > 0) frame_i = 6;
        if (i == 2 && global.weapon == global.WPN_DOUBLE) frame_i = 6;
        if (i == 3 && global.weapon == global.WPN_LASER) frame_i = 6;
        if (i == 4 && global.options >= global.OPT_MAX) frame_i = 6;
        if (i == 5 && global.shield_hp > 0) frame_i = 6;

        if (global.cursor == i + 1) gauge_spr = spr_hud_gauge_orange;
        else gauge_spr = spr_hud_gauge_blue;

        draw_sprite(gauge_spr, frame_i, bx, 212);
    }
}

// Row 2 (y = 220): Life icon (24), lives (40), 1P (64), score (88), HI (160), hi-score (184)
draw_sprite(spr_hud_life_icon, 0, 24, 220);
lv = clamp(max(0, global.lives_val), 0, 99);
if (lv >= 10)
{
    draw_sprite(spr_hud_digits, lv div 10, 32, 220);
    draw_sprite(spr_hud_digits, lv mod 10, 40, 220);
}
else
{
    draw_sprite(spr_hud_digits, lv, 40, 220);
}

draw_sprite(spr_hud_1p, 0, 64, 220);
sc_str = string_replace_all(string_format(global.score_val, 7, 0), " ", "0");
for (i = 0; i < 7; i += 1)
{
    ch = real(string_char_at(sc_str, i + 1));
    draw_sprite(spr_hud_digits, ch, 88 + i * 8, 220);
}

draw_sprite(spr_hud_hi, 0, 160, 220);
hi_str = string_replace_all(string_format(global.hi_score, 7, 0), " ", "0");
for (i = 0; i < 7; i += 1)
{
    ch = real(string_char_at(hi_str, i + 1));
    draw_sprite(spr_hud_digits, ch, 184 + i * 8, 220);
}

// Temporary overlay banner when Stage 1 finishes (until Stage 2 is built)
if (global.gstate == global.GS_STAGE_CLEAR)
{
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(c_white);
    draw_text(128, 96, "STAGE 1 CLEAR");
    draw_text(128, 112, "PRESS ENTER TO REPLAY");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
