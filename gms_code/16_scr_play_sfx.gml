// ============================================================
// 文件: 16_scr_play_sfx.gml
// 放在哪里: 新建脚本 Scripts -> scr_play_sfx -> 把本文件全部粘进去
// 作用: 播一次音效(不循环), 比如攻击、跳跃、被打
// 用法: scr_play_sfx("snd_sfx_attack");
// ============================================================

var snd_name = argument0;
var snd = asset_get_index(snd_name);
if (snd == -1) {
    exit;
}

// 如果已经在播, 先停掉再播(防止连按时叠音)
if (sound_isplaying(snd)) {
    sound_stop(snd);
}
sound_play(snd);
sound_volume(snd, 0.9);
