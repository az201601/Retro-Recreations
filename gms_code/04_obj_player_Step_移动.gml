// ============================================================
// 文件: 04_obj_player_Step_移动.gml
// 放在哪里: obj_player -> Events -> Step -> Execute Code
//           注意: 一个 Step 事件里只能粘一个 Execute Code 块,
//           所以请把 04 和 05 合并到同一个 Step 的同一个代码块里,
//           或者建两个 Step 事件(顺序: 先移动, 再攻击跳跃)。
//           新手最简单: 把 04 + 05 全部复制到同一个 Step 代码块里。
// 作用: 方向键移动 + 走路动画 + 深度排序
// ============================================================

// ---- 无敌/受伤计时递减 ----
if (inv_timer > 0) inv_timer -= 1;
if (hurt_timer > 0) hurt_timer -= 1;
if (attack_cooldown > 0) attack_cooldown -= 1;

// ---- 只有在“站立/走路”状态才能移动 (攻击和跳跃中不能走) ----
var can_move = (state == "idle" || state == "walk");

// ---- 读方向键: 方向键 + WASD 都支持 ----
var move_x = 0;
var move_y = 0;

if (can_move) {
    if (keyboard_check(vk_left) || keyboard_check(ord('A'))) move_x -= 1;
    if (keyboard_check(vk_right) || keyboard_check(ord('D'))) move_x += 1;
    if (keyboard_check(vk_up) || keyboard_check(ord('W'))) move_y -= 1;
    if (keyboard_check(vk_down) || keyboard_check(ord('S'))) move_y += 1;
}

// ---- 移动 ----
x += move_x * walk_speed;
y += move_y * walk_speed_y;

// ---- 限制在可走区域内 (不能走出街道) ----
if (x < walk_left) x = walk_left;
if (x > walk_right) x = walk_right;
if (y < walk_top) y = walk_top;
if (y > walk_bottom) y = walk_bottom;

// ---- 朝向 ----
if (move_x != 0) {
    facing = move_x; // 1 右, -1 左
    image_xscale = facing;
}

// ---- 状态和动画 ----
if (can_move) {
    if (move_x != 0 || move_y != 0) {
        state = "walk";
        sprite_index = spr_player_walk;
        image_speed = 0.2; // 走路动画播放速度
        anim_timer += 1;
    } else {
        state = "idle";
        sprite_index = spr_player_walk;
        image_speed = 0;
        image_index = 0; // 站立用第一帧
    }
}

// ---- 深度排序: y 越大(越靠画面下方)越靠前 ----
// GMS 里 depth 数值越小越靠前, 所以 depth = -y
depth = -y;
