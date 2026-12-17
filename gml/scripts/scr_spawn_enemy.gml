/// scr_spawn_enemy(slot, etype, subtype, sx, sy, flags, wave_grp)
// Allocates and initializes one Stage 1 enemy in global.enemy_slot[slot] (0..9).
// Pass slot = -1 to scan 0..9 for the first free slot (returns noone if full).
// Matches PRG $A3D8-$A59F + $AE1C-$AE7A initialization.

var slot, etype, subtype, sx, sy, flg, wgrp, i, inst, is_red;
slot = argument0;
etype = argument1;
subtype = argument2;
sx = argument3;
sy = argument4;
flg = argument5;
wgrp = argument6;

if (slot < 0)
{
    for (i = 0; i < 10; i += 1)
    {
        if (!instance_exists(global.enemy_slot[i]))
        {
            slot = i;
            break;
        }
    }
    if (slot < 0)
    {
        return noone;
    }
}

is_red = ((flg & 1) != 0);

inst = instance_create(sx, sy, obj_enemy);
global.enemy_slot[slot] = inst;

inst.slot = slot;
inst.etype = etype;
inst.subtype = subtype;
inst.is_red = is_red;
inst.flags = flg;
inst.wave_grp = wgrp;      // 0=none, 2 or 3=active 4+ wave group that drops capsule on last kill
inst.hp = 1;
inst.dmg = 0;
inst.size_idx = 0;         // 0=16x16, 1=32x32, 2=48x48, 3=16x2
inst.score_pts = 100;
inst.exp_type = 1;
inst.exp_sfx = snd_sfx_enemy_explode;
inst.vx = 0;
inst.vy = 0;
inst.grav = 0;
inst.phase = 0;
inst.timer = 0;
inst.fire_timer = 0;       // 0 = does not fire
inst.fire_reload = 0;
inst.anim_timer = 7;
inst.frame_idx = 0;
inst.bounce_cnt = 0;
inst.hatch_waves = 0;
inst.hatch_rem = 0;
inst.hatch_cooldown = 0;
inst.walk_dir = 1;
inst.is_secret = false;
inst.depth = -12;          // In front of background trees by default

switch (etype)
{
    case global.ET_GARUN: // $04: parabolic wave
        inst.vx = -2.0;
        inst.vy = 2.0;
        inst.grav = 0.125;
        inst.anim_timer = 7;
        break;

    case global.ET_FAN: // $05: 4-ship formation (turns at x < 96)
        inst.vx = -2.0;
        inst.vy = 0;
        inst.exp_type = 0;
        inst.anim_timer = 7;
        if (sy < 112)
        {
            inst.phase = 0; // Approach top, loop down
            inst.walk_dir = 1;
        }
        else
        {
            inst.phase = 0; // Approach bottom, loop up
            inst.walk_dir = -1;
        }
        break;

    case global.ET_JUMPER: // $06: hopping enemy
        inst.vx = -2.0;
        inst.vy = -3.0;
        inst.grav = 0.125;
        inst.depth = 0; // Behind trees (OAM priority bit $20)
        inst.anim_timer = 7;
        break;

    case global.ET_DUCKER_FLOOR: // $07: floor walker entering from left (x = 16)
    case global.ET_DUCKER_CEIL:  // $13: ceiling walker
        inst.x = 16;
        inst.vx = 1.0;
        inst.walk_dir = 1;
        inst.phase = 0; // 7-phase state machine (PRG $B65C)
        inst.timer = 0;
        inst.fire_reload = global.DUCK_FIRE[clamp(global.rank, 0, 7)];
        inst.fire_timer = 0;
        inst.exp_sfx = snd_sfx_ducker_explode;
        inst.depth = 0; // Behind trees
        break;

    case global.ET_RUGAL: // $08: tracks player Y at +/-0.5, lunges at vx=-2 when aligned
        inst.vx = -1.0;
        inst.vy = 0;
        inst.frame_idx = 2; // Level
        break;

    case global.ET_RUSH_FLOOR: // $09: hatch-spawned (rises 10f then until y <= py, then left)
        inst.vx = -global.SCROLL_SPEED;
        inst.vy = -2.0;
        inst.timer = 10;
        inst.fire_reload = global.RUSH_FIRE[clamp(global.rank, 0, 8)];
        inst.fire_timer = inst.fire_reload;
        inst.anim_timer = 4;
        inst.depth = 0; // Behind trees
        break;

    case global.ET_RUSH_CEIL: // $0C: hatch-spawned (descends 20f then until y >= py, then left)
        inst.vx = -global.SCROLL_SPEED;
        inst.vy = 2.0;
        inst.timer = 20;
        inst.fire_reload = global.RUSH_FIRE[clamp(global.rank, 0, 8)];
        inst.fire_timer = inst.fire_reload;
        inst.anim_timer = 4;
        inst.depth = 0; // Behind trees
        break;

    case global.ET_VOLCANO_ROCK: // $0A: velocity assigned by caller ($C48F)
        inst.exp_sfx = snd_sfx_rock_explode;
        inst.depth = -12;
        break;

    case global.ET_HATCH_FLOOR: // $0F: 32x32 floor hatch, 5 HP, turns red at dmg >= 3
    case global.ET_HATCH_CEIL:  // $10: 32x32 ceiling hatch
        inst.hp = 5;
        inst.size_idx = 1;
        inst.score_pts = 1000;
        inst.exp_type = 2;
        inst.exp_sfx = snd_sfx_hatch_explode;
        inst.hatch_waves = 2;
        inst.hatch_rem = 0;
        inst.hatch_cooldown = 0;
        inst.depth = 0; // Behind trees
        break;

    case global.ET_TURRET_FLOOR: // $11: Dee-01 floor turret
    case global.ET_TURRET_CEIL:  // $12: Dee-01 ceiling turret
        // Aimed bullet fire interval scales with rank (PRG $AE67 + $BBB7)
        inst.fire_reload = max(40, 120 - global.rank * 12);
        inst.fire_timer = 32;
        inst.depth = 0; // Behind trees
        break;

    case global.ET_SECRET_1UP: // $27: hidden 1UP at $0A68, y=96 (if thousands digit even)
        inst.is_secret = true;
        inst.depth = -25;
        break;

    case global.ET_SECRET_5000: // $29: hidden 5000 pts at $05F0, y=164
        inst.is_secret = true;
        inst.depth = -25;
        break;
}

return inst;
