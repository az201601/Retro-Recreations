// ============================================================
// 文件: 06_obj_player_Draw_无敌闪烁.gml
// 放在哪里: obj_player -> Events -> Draw -> Execute Code
// 作用: 画玩家, 无敌时闪烁, 跳跃时画在 y - z 的位置
// 注意: 如果你用了 Draw 事件, 就不要再用默认的 Draw Self,
//       否则会画两次。obj_player 只保留这个 Draw 事件即可。
// ============================================================

// 无敌闪烁: inv_timer > 0 时, 每 4 帧跳过一帧不画
if (inv_timer > 0 && (inv_timer mod 8) < 4) {
    // 这一帧不画, 直接跳过 (像原作被打后闪烁)
} else {
    // 画精灵: x, y - z (z 是跳跃高度)
    draw_sprite_ext(sprite_index, image_index, x, y - z, image_xscale, 1, 0, c_white, 1);
}

// ---- 调试用(可选): 画一个小红点显示判定中心, 方便你对位置 ----
// draw_circle_color(x, y, 2, c_red, c_red, false);
