// ============================================================
// 文件: 15_scr_play_music.gml
// 放在哪里: 新建脚本 Scripts -> scr_play_music -> 把本文件全部粘进去
// 作用: 播背景音乐(循环), 先停掉旧音乐再播新音乐
// 用法: 在其他代码里写 scr_play_music("snd_music_title");
//       注意参数是字符串名字, 这样声音没建好时不会直接报错
// ============================================================

var snd_name = argument0; // 传进来的声音名字, 比如 "snd_music_title"

// 先用 asset_get_index 找声音, 找不到就什么都不做(不报错)
var snd = asset_get_index(snd_name);
if (snd == -1) {
    exit;
}

// 停掉所有正在播的声音, 再播新的(循环)
sound_stop_all();
sound_loop(snd);
sound_volume(snd, 0.8); // 音量 0~1, 0.8 比较合适
