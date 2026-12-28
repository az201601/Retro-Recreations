// ============================================================
// 文件: 08_obj_enemy_Step_AI.gml
// 放在哪里: obj_enemy -> Events -> Step -> Execute Code
// 作用: 敌人 AI: 朝玩家走, 靠近就攻击玩家, 被打就扣血/死亡
// ============================================================

// 计时递减
if (attack_cooldown > 0) attack_cooldown -= 1;
if (hurt_timer > 0) hurt_timer -= 1;

// 如果玩家不存在(比如回标题了), 敌人就站着不动
if (!instance_exists(obj_player)) {
    exit;
}

var px = obj_player.x;
var py = obj_player.y;

// ---- 受伤状态: 先播受伤动画, 结束再走 ----
if (hurt_timer > 0) {
    sprite_index = spr_enemy_hurt;
    image_speed = 0;
} else if (state == "hurt") {
    state = "walk";
    sprite_index = spr_enemy_walk;
    image_speed = 0.15;
}

// ---- 攻击计时 ----
if (attack_timer > 0) {
    attack_timer -= 1;
    if (attack_timer == 0) {
        state = "walk";
        sprite_index = spr_enemy_walk;
        image_speed = 0.15;
    }
}

// ---- 只有 walk 状态才追玩家 ----
if (state == "walk") {
    sprite_index = spr_enemy_walk;
    image_speed = 0.15;

    var dx = px - x;
    var dy = py - y;

    // 朝向玩家
    if (dx != 0) {
        facing = (dx > 0) ? 1 : -1;
        image_xscale = facing;
    }

    // 判断是否在攻击范围: x 近 且 y(深度)也近
    var in_range = (abs(dx) < attack_range_x) && (abs(dy) < attack_range_y);

    if (in_range) {
        // 开始攻击玩家
        if (attack_cooldown <= 0) {
            state = "attack";
            sprite_index = spr_enemy_attack;
            image_speed = 0.3;
            image_index = 0;
            attack_timer = 12;
            attack_cooldown = 40; // 攻击间隔, 防止连打

            // 直接扣玩家血 (原型简化: 不用 hitbox, 靠近就打)
            // 玩家无敌时不扣血
            if (obj_player.inv_timer <= 0) {
                global.hp -= 8;
                obj_player.hurt_timer = 10;
                obj_player.inv_timer = 60; // 无敌 1 秒
                scr_play_sfx("snd_sfx_hurt");
            }
        }
    } else {
        // 朝玩家走: 先对齐 y(深度), 再走 x
        // 这样敌人会先走到和玩家同一条“街道线”上, 再靠近, 像原作
        if (abs(dy) > 2) {
            y += (dy > 0) ? walk_speed * 0.7 : -walk_speed * 0.7;
        }
        if (abs(dx) > 4) {
            x += (dx > 0) ? walk_speed : -walk_speed;
        }
        // 限制在街道内
        if (y < walk_top) y = walk_top;
        if (y > walk_bottom) y = walk_bottom;
    }
}

// ---- 深度排序 ----
depth = -y;
