// obj_area_intro: Draw event; title room and application surface are 256x240.
draw_clear(c_black);

if (intro_frame >= 1 && intro_frame <= 2) {
    // First the labels and multiplication sign appear without the numbers.
    draw_sprite(spr_area_intro_partial, 0, 0, 0);
} else if (intro_frame >= 3 && intro_frame <= 122) {
    // First-area HUD, AREA/ROUND labels, and starting values.
    draw_sprite(spr_area_intro_art, 0, 0, 0);
    var anim;
    anim = floor((intro_frame - 3) / 5) mod 4;
    draw_sprite(spr_area_intro_player, anim, 80, 144);
}
// Frame 0 and frames 123 onward remain black until the gameplay handoff.
