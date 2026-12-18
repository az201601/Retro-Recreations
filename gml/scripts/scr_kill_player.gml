/// scr_kill_player(ignore_shield)
// Triggers Vic Viper's 120-frame death sequence (PRG $C1B8-$C1F5).
// Terrain collisions pass ignore_shield = true (terrain bypasses shield in Gradius).
// (Shield damage absorption is added in Step 7 when Shield & snd_sfx_metal_hit arrive.)

var ignore_shield;
ignore_shield = argument0;

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}

// Begin 120-frame death sequence (PRG $C1E0 = $78)
global.player_inst.alive = false;
global.player_inst.death_timer = 0;
global.player_inst.depth = -10; // Explosion renders in front of foreground trees (depth -8)
global.gstate = global.GS_DYING;
global.state_timer = global.DEATH_DELAY;
global.scroll_frozen = true;

// Save checkpoint power-up cursor rule: non-zero resets to 1 on respawn (PRG $97AB)
if (global.cursor > 0)
{
    global.saved_cursor = 1;
}
else
{
    global.saved_cursor = 0;
}

// Stop BGM & rumble, play player death SFX ($F7)
scr_play_bgm(noone, false, 0, 0);
if (global.rumble_inst != noone)
{
    audio_stop_sound(global.rumble_inst);
    global.rumble_inst = noone;
}
audio_play_sound(snd_sfx_player_death, 9, false);
