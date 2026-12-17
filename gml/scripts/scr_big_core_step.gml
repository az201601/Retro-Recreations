/// scr_big_core_step()
// Updates Big Core (Stage 1 boss, PRG $B850-$BB30).
// Enters from right at vx = -1 until x < 164 (+2 retreat if player flies behind).
// Tracks player vertically (y clamped 24..168) at BC_VY[rank], fires 4 lasers every BC_FIRE[rank].
// Core state cycles: 0=red invuln, 1..4=cyan vuln, 5=red warning, 6=self-destruct (0 pts).

var bc, px, py, r_idx, vy_spd, i, lspd;
bc = global.boss_inst;
if (!instance_exists(bc)) exit;

if (instance_exists(global.player_inst) && global.player_inst.alive)
{
    px = global.player_inst.x;
    py = global.player_inst.y;
}
else
{
    px = 80;
    py = 96;
}

r_idx = clamp(global.rank, 0, 8);

if (bc.dying)
{
    bc.death_timer -= 1;
    if ((bc.death_timer mod 10) == 0)
    {
        scr_spawn_explosion(bc.x + irandom_range(-8, 16), bc.y + irandom_range(-20, 12), 4);
    }
    if (bc.death_timer <= 0)
    {
        with (bc) instance_destroy();
        global.boss_inst = noone;
        global.gstate = global.GS_POST_BOSS;
        global.scroll_frozen = false;
        global.konami_uses += 1; // +1 Konami code allowance per defeated boss (PRG $B9F5)
    }
    exit;
}

// 1. Horizontal entry & retreat (PRG $B890)
if (!bc.entered)
{
    bc.x -= 1.0;
    if (bc.x < 164)
    {
        bc.entered = true;
        bc.core_state = 1; // Open to cyan vulnerable phase
        bc.core_timer = 180;
    }
}
else
{
    // If player passes behind Big Core, slide right at +2 (PRG $B8A8)
    if (px >= bc.x && bc.x < 216)
    {
        bc.x += 2.0;
    }
    else if (bc.x > 164)
    {
        bc.x -= 1.0;
    }

    // 2. Vertical tracking (PRG $B8C8: y clamped 24..168)
    vy_spd = global.BC_VY[r_idx];
    if (abs(py - bc.y) > vy_spd)
    {
        bc.y += sign(py - bc.y) * vy_spd;
    }
    bc.y = clamp(bc.y, 24, 168);

    // 3. 4-laser firing (PRG $BAD0)
    bc.fire_timer -= 1;
    if (bc.fire_timer <= 0)
    {
        bc.fire_timer = global.BC_FIRE[r_idx];
        lspd = -global.BC_LSPD[r_idx];
        for (i = 0; i < 4; i += 1)
        {
            scr_fire_enemy_bullet(bc.x + global.BC_LX[i], bc.y + global.BC_LY[i], 0, true, lspd);
        }
        audio_play_sound(snd_sfx_laser, 5, false);
    }

    // 4. Core phase timer (0=red invuln, 1..4=cyan vuln, 5=red warning, 6=self-destruct 0 pts)
    bc.core_timer -= 1;
    if (bc.core_timer <= 0)
    {
        bc.core_state += 1;
        if (bc.core_state >= 6)
        {
            // Self-destruct without 10,000-pt bonus (PRG $B992)
            bc.dying = true;
            bc.death_timer = 60;
            scr_play_bgm(noone, false, 0, 0);
            audio_play_sound(snd_sfx_boss_explode, 9, false);
            exit;
        }
        bc.core_timer = 240;
    }
}
