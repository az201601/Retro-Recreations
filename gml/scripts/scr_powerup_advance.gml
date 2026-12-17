/// scr_powerup_advance()
// Handles collecting a red power-up capsule (PRG $894B-$8973, $CE89).
// Awards 500 pts, advances cursor 1..6 (wrapping 7 -> 1), and triggers the
// NES secret wrap bonus based on the score's thousands digit (floor(score / 1000) mod 10).

var td;
global.cursor += 1;
if (global.cursor >= 7)
{
    // PRG $CE89 reads low nibble of $07E5 = thousands digit of 7-digit score
    td = floor(global.score_val / 1000) mod 10;
    if (td == 0)
    {
        global.autofire_delay = global.AUTOFIRE_RAPID; // 4-frame rapid autofire!
    }
    if (td == 5)
    {
        scr_add_score(10000);
    }
    global.cursor = 1;
}

scr_add_score(500);
audio_play_sound(snd_sfx_capsule_red, 6, false);
