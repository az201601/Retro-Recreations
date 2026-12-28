// ============================================================
// 文件: 11_obj_pizza_Create_Step.gml
// 放在哪里: 新建对象 obj_pizza
//   - Create 事件粘【Create 部分】
//   - Step 事件粘【Step 部分】
//   - Collision -> obj_player 事件粘【Collision 部分】
// 作用: 披萨道具, 玩家碰到回血
// 前提: 精灵 spr_pizza (新手先用黄色圆圈占位)
// ============================================================

// ---------- Create 部分 ----------
depth = -y;

// ---------- Step 部分 ----------
depth = -y;
// (原型: 披萨不会动, 不会消失, 玩家碰到就回血)

// ---------- Collision 部分 (obj_pizza 碰 obj_player) ----------
global.hp += 30;
if (global.hp > global.max_hp) global.hp = global.max_hp;
scr_play_sfx("snd_sfx_pizza");
instance_destroy();
