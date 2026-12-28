// ============================================================
// 文件: 17_obj_stage_Step_刷怪和滚动.gml
// 放在哪里: 新建对象 obj_stage
//   - Create 事件粘【Create 部分】
//   - Step 事件粘【Step 部分】
// 作用: 第一关刷怪 + 背景滚动 + 过关判断
// 前提: 房间 room_stage1 要开 Views(视图), 房间宽 3000, 高 240
//       背景图 spr_bg_stage1 要平铺, 见教程第 7 节
// ============================================================

// ---------- Create 部分 ----------
spawn_timer = 0;      // 刷怪计时
spawn_interval = 120; // 每 120 帧(2秒)刷一个敌人
enemies_spawned = 0;  // 已刷敌人总数
max_enemies = 20;     // 第一关最多刷 20 个(原型)

// 播第一关音乐
if (asset_get_index("snd_music_stage1") != -1) {
    scr_play_music("snd_music_stage1");
}

// ---------- Step 部分 ----------

// ---- 刷怪 ----
spawn_timer -= 1;
if (spawn_timer <= 0 && enemies_spawned < max_enemies) {
    spawn_timer = spawn_interval;
    enemies_spawned += 1;
    // 在玩家右边刷敌人(视图右边缘外一点)
    var sx = view_xview[0] + view_wview[0] + 20;
    var sy = 120 + random(60); // 随机 y, 在街道范围内
    instance_create(sx, sy, obj_enemy);
}

// ---- 背景滚动: 跟着玩家走 ----
// 玩家在视图中间时, 视图跟着玩家; 玩家在最左/最右时, 视图停住
if (instance_exists(obj_player)) {
    var target_x = obj_player.x - view_wview[0] / 2;
    // 限制视图不能超出房间
    if (target_x < 0) target_x = 0;
    if (target_x > room_width - view_wview[0]) target_x = room_width - view_wview[0];
    view_xview[0] = target_x;
    view_yview[0] = 0; // 第一关上下不滚动(房间高就是 240)

    // 关卡进度
    global.stage_x = obj_player.x;

    // ---- 过关判断(原型): 走到关卡末尾 ----
    if (obj_player.x > global.stage_length - 40) {
        // 先停音乐, 播过关音效, 回标题(原型, 正式版应进下一关)
        sound_stop_all();
        scr_play_sfx("snd_sfx_clear");
        room_goto(room_title);
    }
}
