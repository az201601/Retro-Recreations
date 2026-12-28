// ============================================================
// 文件: 07_obj_enemy_Create.gml
// 放在哪里: 新建对象 obj_enemy -> Events -> Create -> Execute Code
// 作用: 敌人(脚兵)一出生准备变量
// 前提: 已建好精灵 spr_enemy_walk / spr_enemy_attack / spr_enemy_hurt
//       (新手先用紫色方块占位, 原作脚兵是紫色的)
// ============================================================

hp = 30;               // 敌人生命, 玩家攻击一次 10, 打 3 下死
max_hp = 30;
walk_speed = 1;        // 敌人走路速度, 比玩家慢
state = "walk";        // walk / attack / hurt / dead
facing = -1;           // 敌人一般从右边来, 朝左
attack_timer = 0;
attack_cooldown = 0;
hurt_timer = 0;
anim_timer = 0;

// 攻击范围: 离玩家多近开始攻击
attack_range_x = 20;
attack_range_y = 10;

// 敌人可走区域 (和玩家一样, 街道范围)
walk_top = 110;
walk_bottom = 185;

// 初始精灵
sprite_index = spr_enemy_walk;
image_speed = 0.15;
image_xscale = facing;

// 深度排序初始值 (Step 里会每步更新)
depth = -y;
