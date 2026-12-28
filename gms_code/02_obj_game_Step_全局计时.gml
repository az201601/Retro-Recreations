// ============================================================
// 文件: 02_obj_game_Step_全局计时.gml
// 放在哪里: obj_game -> Events -> Step -> Execute Code
// 作用: 每一步(每帧)都执行, 负责全局小事: 音乐开关、死亡重生等
// ============================================================

// 按 M 键开关音乐 (方便你调试时静音)
if (keyboard_check_pressed(ord('M'))) {
    global.music_on = !global.music_on;
    if (!global.music_on) {
        // 停止所有声音 (GMS1.4 用 sound_stop_all)
        sound_stop_all();
    } else {
        // 重新播当前房间的音乐 (名字在 obj_title / obj_stage 里设置)
        if (asset_get_index("snd_music_title") != -1 && room == room_title) {
            scr_play_music("snd_music_title");
        }
        if (asset_get_index("snd_music_stage1") != -1 && room == room_stage1) {
            scr_play_music("snd_music_stage1");
        }
    }
}

// 玩家生命 <=0 时: 扣一条命, 回到出生点, 满血重生
// (obj_player 在 Create 里把自己登记为 global.player, 方便这里找到它)
if (global.hp <= 0) {
    global.lives -= 1;
    if (global.lives < 0) {
        // 命用完了: 回标题画面, 分数清零
        global.score = 0;
        global.hp = global.max_hp;
        global.lives = 2;
        room_goto(room_title);
    } else {
        global.hp = global.max_hp;
        // 找到玩家, 把它送回出生点
        if (instance_exists(obj_player)) {
            obj_player.x = 64;
            obj_player.y = 160;
            obj_player.state = "idle"; // 状态变量, 见 03 号文件
            obj_player.inv_timer = 120; // 无敌时间(帧), 防止刚重生又被打
        }
    }
}
