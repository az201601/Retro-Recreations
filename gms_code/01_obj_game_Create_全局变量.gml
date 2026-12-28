// ============================================================
// 文件: 01_obj_game_Create_全局变量.gml
// 放在哪里: 新建对象 obj_game -> Events -> Create -> Execute Code
//           把本文件全部内容复制粘贴进去
// 作用: 游戏一开始只执行一次, 用来保存全局变量
//       (分数、生命、选了哪个忍者、当前关卡等)
// ============================================================

// ---- 全局变量 (global. 开头, 所有对象都能读) ----
global.score = 0;          // 分数, 原作 HUD 里显示 "2 PTS" "3 PTS"
global.lives = 2;          // 剩余命数, 原作显示 "REST 2"
global.max_hp = 100;       // 最大生命
global.hp = 100;           // 当前生命, 满血 100
global.stage = 1;          // 当前关卡, 第一关 = 1
global.turtle = 0;         // 选了哪个忍者: 0=莱昂纳多 1=米开朗基罗 2=唐纳泰罗 3=拉斐尔
global.turtle_name = "LEO"; // HUD 左上角显示的名字

// ---- 房间/滚动相关 ----
global.stage_length = 3000; // 第一关总长度(像素), 玩家走到这里算过关(原型先用假数值)
global.stage_x = 0;         // 当前关卡进度 x, obj_stage 每步更新

// ---- 音乐开关 (按 M 键可以开关, 方便调试) ----
global.music_on = true;

// ---- 随机数种子 (让敌人刷怪位置每次不一样) ----
randomize();

// ---- 先播标题音乐 (如果声音已经建好, 名字叫 snd_music_title) ----
// 注意: 如果你还没建声音, 这一行会报错。先建声音再粘代码, 见教程第5节。
// 为了让新手不报错, 这里先判断声音是否存在再播放:
if (asset_get_index("snd_music_title") != -1) {
    scr_play_music("snd_music_title");
}
