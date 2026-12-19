/// scr_init_checkpoint()
// Resets per-life Stage 1 state, player, shots, capsules, and BGM at global.checkpoint_screen.
// Matches PRG $9B3E-$9C44 (currently populated through Step 7).

var i;

// Clear active enemies/effects as well as player projectiles and capsules.
with (obj_enemy) instance_destroy();
with (obj_explosion) instance_destroy();
with (obj_popup) instance_destroy();
for (i = 0; i < global.ENEMY_POOL; i += 1) global.enemy_slot[i] = noone;

// Clear active projectiles, capsules & reset 9-slot player shot pool
with (obj_player_shot)
{
    instance_destroy();
}
with (obj_capsule)
{
    instance_destroy();
}
for (i = 0; i < global.PSHOT_MAX; i += 1)
{
    global.pshot_slot[i] = noone;
}

// Clear & respawn foreground green-trees overlay at depth = -8
with (obj_fg_trees)
{
    instance_destroy();
}
instance_create(0, 0, obj_fg_trees);

// Clear & respawn Vic Viper at ($50, $60) = (80, 96)
with (obj_player)
{
    instance_destroy();
}
global.player_inst = instance_create(global.PL_SPAWN_X, global.PL_SPAWN_Y, obj_player);

// Reset power-ups (cursor restores to 1 if it was non-zero on death; PRG $97AB)
global.speed_lvl = 0;                       // NES $40 (0 -> 1.0 px/f)
global.has_missile = 0;                     // NES $41
global.cursor = global.saved_cursor;        // NES $42 (0..6)
global.weapon = global.WPN_NORMAL;          // NES $44
global.options = 0;                         // NES $45 (0..2)
global.shield_hp = 0;                       // NES $46 (0..5)
global.capsule_counter = 0;                 // NES $47 (every 16th capsule is blue)
global.autofire_delay = global.AUTOFIRE_NORMAL; // NES $35 (20 or 4)
global.rank = 0;                            // NES $17 (0..7)
global.konami_idx = 0;                      // NES $33

// Scroll & stage progression state
global.scroll_x = global.checkpoint_screen * 256; // 0, 512, 1024, 1536, or 2048
global.spawn_cursor = 0;
global.spawn_pending = 0; global.spawn_wait = 0;
while (global.spawn_cursor < global.air_spawn_count && global.air_spawn_at[global.spawn_cursor] < global.scroll_x)
{
    global.spawn_cursor += 1;
}
global.bonus_5000_spawned = (global.scroll_x > 1520);
global.bonus_1up_spawned = (global.scroll_x > 2664);
global.scroll_dx = 0;
global.scroll_frozen = false;
global.boss_defeated = false;               // Step 11 sets true once Big Core is defeated
global.gstate = global.GS_PLAY;
global.state_timer = 0;
global.paused = false;

// Stop any rumble & start matching BGM for the checkpoint screen (PRG $8357)
if (global.rumble_inst != noone)
{
    audio_stop_sound(global.rumble_inst);
    global.rumble_inst = noone;
}
if (global.checkpoint_screen < 4)
{
    scr_play_bgm(snd_bgm_stage_intro, true, global.LOOP_INTRO_S, global.LOOP_INTRO_E);
}
else
{
    scr_play_bgm(snd_bgm_stage1, true, global.LOOP_S1_S, global.LOOP_S1_E);
}
