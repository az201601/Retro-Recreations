/// scr_kill_player(ignore_shield)
// Absorbs a hit on the front Shield (when active and !ignore_shield) or triggers
// Vic Viper's 120-frame death sequence (PRG $C1BD, $C1E0, $C247).
// Terrain collisions pass ignore_shield = true (terrain bypasses shield in Gradius).
// Note: NO post-hit invulnerability frames on Shield; in the NES ROM, bullet absorbs
// are silent (enemy body hits trigger the enemy's explosion SFX in Step 8, and
// snd_sfx_metal_hit $05 is reserved for player shots hitting armored hulls).

var ignore_shield;
ignore_shield = argument0;

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}

if (!ignore_shield && global.shield_hp > 0)
{
    global.shield_hp -= 1;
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
