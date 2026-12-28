// ============================================================
// 文件: 12_obj_title_Create_Step.gml
// 放在哪里: 新建对象 obj_title
//   - Create 事件粘【Create 部分】
//   - Step 事件粘【Step 部分】
// 作用: 标题画面, 按 Enter/Start 进入选人
// 前提: 房间 room_title 的背景图用 assets/screenshots/02_标题画面.png
//       (在房间里设置背景, 不是在对象里画)
// ============================================================

// ---------- Create 部分 ----------
// 播标题音乐
if (asset_get_index("snd_music_title") != -1) {
    scr_play_music("snd_music_title");
}

// ---------- Step 部分 ----------
// 按 Enter 或 X 键进入选人画面
if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord('X'))) {
    scr_play_sfx("snd_sfx_select");
    room_goto(room_select);
}
// 按退格或 Z 键也可以(对应 Select)
if (keyboard_check_pressed(vk_backspace) || keyboard_check_pressed(ord('Z'))) {
    scr_play_sfx("snd_sfx_select");
    room_goto(room_select);
}
