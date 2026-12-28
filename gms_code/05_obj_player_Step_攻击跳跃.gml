// ============================================================
// 文件: 05_obj_player_Step_攻击跳跃.gml
// 放在哪里: 和 04 合并到 obj_player 的同一个 Step 代码块里
//           (先粘 04, 换行, 再粘本文件)
// 作用: X/J = 攻击, Z/K = 跳跃, 攻击时生成 hitbox 打敌人
// ============================================================

// ---- 攻击计时 ----
if (attack_timer > 0) {
    attack_timer -= 1;
    if (attack_timer == 0) {
        // 攻击结束, 回到站立
        state = "idle";
        sprite_index = spr_player_walk;
        image_speed = 0;
    }
}

// ---- 按 X 或 J 开始攻击 (对应 FC 的 A 键) ----
if ((keyboard_check_pressed(ord('X')) || keyboard_check_pressed(ord('J')))
    && attack_cooldown <= 0 && state != "jump" && state != "hurt") {
    state = "attack";
    sprite_index = spr_player_attack;
    image_speed = 0.3;
    image_index = 0;
    attack_timer = attack_duration;
    attack_cooldown = attack_cooldown_time;

    // 生成攻击判定框 (obj_hitbox, 见 10 号文件)
    // 判定框在玩家前方一点, 宽 24 高 16
    var hb = instance_create(x + facing * 16, y, obj_hitbox);
    hb.owner = id;          // 记住是谁打的
    hb.facing = facing;
    hb.damage = 10;         // 一次攻击伤害 10
    hb.life = 6;            // 判定框存在 6 帧

    // 播放攻击音效 (如果建好了)
    scr_play_sfx("snd_sfx_attack");
}

// ---- 按 Z 或 K 跳跃 (对应 FC 的 B 键) ----
if ((keyboard_check_pressed(ord('Z')) || keyboard_check_pressed(ord('K')))
    && on_ground && state != "attack" && state != "hurt") {
    state = "jump";
    on_ground = false;
    jump_v = jump_power;
    sprite_index = spr_player_jump;
    image_speed = 0;
    scr_play_sfx("snd_sfx_jump");
}

// ---- 跳跃物理 (改 z, 不改 y) ----
if (!on_ground) {
    jump_v -= gravity;
    z += jump_v;
    if (z <= 0) {
        z = 0;
        on_ground = true;
        state = "idle";
        sprite_index = spr_player_walk;
        image_speed = 0;
    }
}

// ---- 受伤状态 ----
if (hurt_timer > 0) {
    state = "hurt";
    sprite_index = spr_player_hurt;
    image_speed = 0;
} else if (state == "hurt") {
    state = "idle";
    sprite_index = spr_player_walk;
}
