/// obj_world1 - Draw event
/// The required title_screen font/coin sprites are reused for the authentic 8px-grid HUD.

var hx, score_text, coin_text, time_text, seconds;
hx = view_xview[0];

score_text = string(global.w1_score);
while (string_length(score_text) < 6) {
    score_text = "0" + score_text;
}
coin_text = string(global.w1_coins mod 100);
while (string_length(coin_text) < 2) {
    coin_text = "0" + coin_text;
}
seconds = floor(global.w1_time_frames / 60);
if (seconds < 0) {
    seconds = 0;
}
time_text = string(seconds);
while (string_length(time_text) < 3) {
    time_text = "0" + time_text;
}

draw_set_alpha(1);
draw_set_color(c_white);
scr_draw_smb_text("MARIO", hx + 24, 16);
scr_draw_smb_text(score_text, hx + 24, 24);
draw_sprite(spr_coin, 0, hx + 88, 24);
draw_sprite(spr_smb_font, 63, hx + 96, 24);
scr_draw_smb_text(coin_text, hx + 104, 24);
scr_draw_smb_text("WORLD", hx + 144, 16);
scr_draw_smb_text("1-1", hx + 152, 24);
scr_draw_smb_text("TIME", hx + 200, 16);
scr_draw_smb_text(time_text, hx + 200, 24);

if (global.w1_phase == 3 || global.w1_phase == 4) {
    draw_set_alpha(0.82);
    draw_set_color(c_black);
    draw_rectangle(hx + 24, 80, hx + 232, 152, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
    if (global.w1_phase == 3) {
        scr_draw_smb_text("COURSE CLEAR", hx + 80, 88);
        scr_draw_smb_text("PRESS ENTER", hx + 84, 120);
    } else {
        scr_draw_smb_text("GAME OVER", hx + 88, 88);
        scr_draw_smb_text("PRESS ENTER", hx + 84, 120);
    }
}

draw_set_color(c_white);
draw_set_alpha(1);
