/// scr_add_score(points)
// Adds points, awards 1UP every 100,000 pts (PRG $84D3), caps at 9,999,990,
// and updates global.hi_score.

var pts;
pts = argument0;

global.score_val += pts;
if (global.score_val > global.MAX_SCORE)
{
    global.score_val = global.MAX_SCORE;
    if (global.score_val > global.hi_score)
    {
        global.hi_score = global.score_val;
    }
    exit;
}

while (global.score_val >= global.next_1up && global.next_1up <= 9900000)
{
    global.next_1up += global.EXTRA_LIFE_STEP;
    global.lives_val += 1;
    audio_play_sound(snd_sfx_bonus_1up, 8, false);
}

if (global.score_val > global.hi_score)
{
    global.hi_score = global.score_val;
}
