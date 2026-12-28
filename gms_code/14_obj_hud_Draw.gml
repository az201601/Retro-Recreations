// ============================================================
// 文件: 14_obj_hud_Draw.gml
// 放在哪里: 新建对象 obj_hud -> Events -> Draw -> Execute Code
// 作用: 画 HUD (左上角: 名字/生命/分数/命数, 右上角: 游戏 Logo 位置)
// 注意: GMS1.4 没有 Draw GUI, 所以这里用 view_xview 坐标画,
//       这样滚动时 HUD 不会跟着背景跑。
// ============================================================

// HUD 固定在视图左上角
var hx = view_xview[0] + 8;
var hy = view_yview[0] + 8;

// ---- 背景黑框 ----
draw_set_color(c_black);
draw_rectangle(hx - 4, hy - 4, hx + 110, hy + 36, false);

// ---- 名字 ----
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_text(hx, hy, global.turtle_name);

// ---- 分数 ----
draw_text(hx + 50, hy, string(global.score) + " PTS");

// ---- 生命条 (原作是红/黄小格子, 这里用矩形条简化) ----
var bar_w = 60;
var bar_h = 6;
var hp_ratio = global.hp / global.max_hp;
draw_set_color(c_red);
draw_rectangle(hx, hy + 14, hx + bar_w, hy + 14 + bar_h, false);
draw_set_color(c_yellow);
draw_rectangle(hx, hy + 14, hx + bar_w * hp_ratio, hy + 14 + bar_h, false);

// ---- 命数 ----
draw_set_color(c_white);
draw_text(hx, hy + 24, "REST " + string(global.lives));

// ---- 右上角提示 (原作有 Logo, 这里先写字占位) ----
draw_set_halign(fa_right);
draw_text(view_xview[0] + view_wview[0] - 8, hy, "TURTLES II");
draw_set_halign(fa_left);
