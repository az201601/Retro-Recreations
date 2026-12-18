/// scr_powerup_advance()
// Handles collecting a red power-up capsule (PRG $894B-$8973, $CE89).
// Advances cursor 1..6 (wrapping 7 -> 1), checks the NES secret wrap bonus BEFORE
// adding the 500 pickup points, and plays snd_sfx_capsule_red ($0D).

var td;
global.cursor += 1;
if (global.cursor >= 7)
{
    // PRG $CE89 reads low nibble of $07E5 = thousands digit of the 7-digit score
    td = floor(global.score_val / 1000) mod 10;
    if (td == 0)
    {
        global.autofire_delay = global.AUTOFIRE_RAPID; // 4-frame rapid autofire (PRG $8958)
    }
    if (td == 5)
    {
        scr_add_score(10000); // Secret +10,000 bonus (PRG $8960)
    }
    global.cursor = 1;
}

scr_add_score(500);
audio_play_sound(snd_sfx_capsule_red, 6, false);
