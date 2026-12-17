/// scr_kill_player(ignore_shield)
// Damages the player's Shield (if active and !ignore_shield) or triggers death.
// Note: Terrain collisions pass ignore_shield = true (terrain bypasses shield in Gradius).
// Matches PRG $C140-$C1F5 (NO post-hit invulnerability frames on Shield!).

var ignore_shield;
ignore_shield = argument0;

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}

if (!ignore_shield && global.shield_hp > 0)
{
    global.shield_hp -= 1;
    audio_play_sound(snd_sfx_metal_hit, 6, false);
    exit;
}

// Begin 120-frame death sequence (PRG $C1B8-$C1F0)
global.player_inst.alive = false;
global.player_inst.death_timer = 0;
global.gstate = global.GS_DYING;
global.state_timer = global.DEATH_DELAY;
global.scroll_frozen = true;

// Save checkpoint power-up cursor rule: non-zero resets to 1 on respawn (PRG $C1C5)
if (global.cursor > 0)
{
    global.saved_cursor = 1;
}
else
{
    global.saved_cursor = 0;
}

// Stop BGM & rumble, play player death SFX
scr_play_bgm(noone, false, 0, 0);
if (global.rumble_inst != noone)
{
    audio_stop_sound(global.rumble_inst);
    global.rumble_inst = noone;
}
audio_play_sound(snd_sfx_player_death, 9, false);
