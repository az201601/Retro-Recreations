// ============================================================
// 文件: 13_obj_select_Create_Step.gml
// 放在哪里: 新建对象 obj_select
//   - Create 事件粘【Create 部分】
//   - Step 事件粘【Step 部分】
//   - Draw 事件粘【Draw 部分】(画选人框和名字)
// 作用: 选人画面, 方向键选忍者, X/Enter 确认, 进入第一关
//       原作选人: 左上莱昂纳多(蓝), 右上米开朗基罗(橙),
//                 左下唐纳泰罗(紫), 右下拉斐尔(红)
//       截图见 assets/screenshots/03_选人画面.png
// ============================================================

// ---------- Create 部分 ----------
choice = 0; // 0=左上 1=右上 2=左下 3=右下
choice_timer = 0; // 防止按住方向键乱跳

// ---------- Step 部分 ----------
choice_timer -= 1;

// 左右选
if (choice_timer <= 0) {
    if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord('A'))) {
        choice -= 1;
        if (choice < 0) choice += 4;
        choice_timer = 10;
        scr_play_sfx("snd_sfx_select");
    }
    if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord('D'))) {
        choice += 1;
        if (choice > 3) choice -= 4;
        choice_timer = 10;
        scr_play_sfx("snd_sfx_select");
    }
    if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord('W'))) {
        choice -= 2;
        if (choice < 0) choice += 4;
        choice_timer = 10;
        scr_play_sfx("snd_sfx_select");
    }
    if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord('S'))) {
        choice += 2;
        if (choice > 3) choice -= 4;
        choice_timer = 10;
        scr_play_sfx("snd_sfx_select");
    }
}

// 确认: 进入第一关
if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord('X'))) {
    global.turtle = choice;
    if (choice == 0) global.turtle_name = "LEO";
    if (choice == 1) global.turtle_name = "MIKE";
    if (choice == 2) global.turtle_name = "DON";
    if (choice == 3) global.turtle_name = "RAPH";
    global.hp = global.max_hp;
    global.score = 0;
    scr_play_sfx("snd_sfx_select");
    room_goto(room_stage1);
}

// ---------- Draw 部分 ----------
// 在选人框上画一个白色方框表示当前选中的忍者
// 房间是 256x240, 四个框的位置按截图估算, 你要根据自己的背景图微调
var box_x = 0;
var box_y = 0;
if (choice == 0) { box_x = 20; box_y = 50; }
if (choice == 1) { box_x = 140; box_y = 50; }
if (choice == 2) { box_x = 20; box_y = 140; }
if (choice == 3) { box_x = 140; box_y = 140; }

draw_set_color(c_white);
draw_rectangle(box_x, box_y, box_x + 96, box_y + 80, true);

// 画名字
draw_set_halign(fa_center);
draw_set_valign(fa_middle);
draw_text(box_x + 48, box_y + 90, global.turtle_name);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
