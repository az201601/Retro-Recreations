// ============================================================
// 文件: 09_obj_enemy_Collision_hitbox.gml
// 放在哪里: obj_enemy -> Events -> Collision -> obj_hitbox -> Execute Code
// 作用: 玩家的攻击判定框碰到敌人时, 敌人扣血
// 注意: obj_hitbox 必须有碰撞掩码(精灵), 见 10 号文件
// ============================================================

// other 是碰到的 hitbox
if (other.owner != id) { // 防止自己打自己(原型里 owner 是玩家, 不会是敌人, 但写上更安全)
    hp -= other.damage;
    hurt_timer = 8;
    state = "hurt";

    // 击退: 敌人往后退一点
    x += other.facing * 4;

    // 播放被打音效
    scr_play_sfx("snd_sfx_hit");

    // 死亡判断
    if (hp <= 0) {
        global.score += 1; // 原作是 1 个敌人 = 1 PTS(原型简化)
        // 30% 概率掉披萨(回血道具)
        if (random(1) < 0.3) {
            instance_create(x, y, obj_pizza);
        }
        instance_destroy(); // 敌人消失
    }
}
