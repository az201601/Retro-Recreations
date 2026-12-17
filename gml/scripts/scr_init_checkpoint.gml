/// scr_init_checkpoint()
// Resets Stage 1 playfield, entities, player, and power-ups at global.checkpoint_screen.
// Matches PRG $9B3E-$9C44.

var i;

// Clear active gameplay instances
with (obj_player) instance_destroy();
with (obj_player_shot) instance_destroy();
with (obj_enemy) instance_destroy();
with (obj_enemy_bullet) instance_destroy();
with (obj_capsule) instance_destroy();
with (obj_explosion) instance_destroy();
with (obj_popup) instance_destroy();
with (obj_big_core) instance_destroy();

// Reset fixed NES entity slot tables
for (i = 0; i < 10; i += 1)
{
    global.enemy_slot[i] = noone;
    global.bullet_slot[i] = noone;
}
for (i = 0; i < 9; i += 1)
{
    global.pshot_slot[i] = noone;
}
global.boss_inst = noone;

// Reset power-ups (all cleared except cursor which resets to 1 if non-zero before death)
global.speed_lvl = 0;                       // $40
global.has_missile = 0;                     // $41
global.cursor = global.saved_cursor;        // $42 (0..6)
global.weapon = global.WPN_NORMAL;          // $44 (0=normal, 1=laser, 2=double)
global.options = 0;                         // $45 (0..2)
global.shield_hp = 0;                       // $46 (0..5)
global.capsule_counter = 0;                 // $47 (every 16th is blue)
global.autofire_delay = global.AUTOFIRE_NORMAL; // $35 (20 or 4)
global.rank = 0;                            // $17
global.hatches_killed_even = 0;             // $5F (secret Stage 1->3 warp flag tracking)
global.warp_ready = false;                  // $39

// Scroll & progression state
global.scroll_x = global.checkpoint_screen * 256; // 0, 512, 1024, 1536, or 2048
global.scroll_frozen = false;               // $5B
global.gstate = global.GS_PLAY;
global.state_timer = 0;                     // $4C
global.volcano_timer = 0;                   // $4C/$4D
global.volcano_idx = 0;                     // $69 during volcano
global.spawner_enabled = true;              // $60
global.konami_idx = 0;
global.paused = false;

// Advance spawn pointer to first entry at or after current checkpoint scroll_x
global.spawn_ptr = 0;
while (global.spawn_ptr < global.s1_spawn_count && global.sp_sc[global.spawn_ptr] < global.scroll_x)
{
    global.spawn_ptr += 1;
}

// Active multi-enemy wave state ($64-$6F)
global.wave_rem = 0;
global.wave_total = 0;
global.wave_delay_cfg = 0;
global.wave_delay = 0;
global.wave_et = 0;
global.wave_st = 0;
global.wave_x = 0;
global.wave_y = 0;
global.wave_dy = 0;
global.wave_flg = 0;
global.wave_grp_toggle = 0;   // $49 toggles between 2 and 3
global.wave_grp_rem[2] = 0;   // $4A
global.wave_grp_rem[3] = 0;   // $4B

// Spawn foreground green-trees layer helper if missing
if (!instance_exists(obj_fg_trees))
{
    instance_create(0, 0, obj_fg_trees);
}

// Spawn Vic Viper at ($50, $60) = (80, 96)
global.player_inst = instance_create(global.PL_SPAWN_X, global.PL_SPAWN_Y, obj_player);

// Stop rumble & start appropriate BGM for checkpoint screen ($8357)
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
