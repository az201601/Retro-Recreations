/// scr_play_bgm(sound_index, loops, loop_start_s, loop_end_s)
// Stops any current BGM and starts a new track with exact ROM loop points.
// Pass noone as sound_index to silence BGM.

var snd, loops, ls, le;
snd = argument0;
loops = argument1;
ls = argument2;
le = argument3;

if (global.bgm_inst != noone)
{
    audio_stop_sound(global.bgm_inst);
    global.bgm_inst = noone;
}
if (global.bgm_snd != noone)
{
    audio_stop_sound(global.bgm_snd);
    global.bgm_snd = noone;
}

global.bgm_snd = snd;
global.bgm_loop_start = ls;
global.bgm_loop_end = le;
global.bgm_past_intro = false;
global.bgm_last_seek_frame = -999;
global.bgm_gain = 1;

if (snd != noone)
{
    global.bgm_inst = audio_play_sound(snd, 10, loops);
    audio_sound_gain(global.bgm_inst, 1, 0);
}
