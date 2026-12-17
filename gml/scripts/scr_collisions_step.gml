/// scr_collisions_step()
// Runs exact NES Gradius collision checks (PRG $BFE2-$C40E):
//   1. Player shots vs Big Core (core 16x2 BEFORE hull 48x48, matching slot 9 -> 8 priority!)
//   2. Player shots vs enemies (slots 9..0)
//   3. Player vs enemies & secret bonuses ($27 1UP, $29 5000)
//   4. Player vs Big Core hull
//   5. Player vs enemy bullets / Big Core lasers
//   6. Player vs power-up capsules (red / blue)
//   7. Player vs terrain bitmap (bypasses shield!)

var i, j, s, st, ax, ay, xwid, en, sz, dx, dy, bc, pl, b, cap, dmg_amt, consume, pop, td, en_clear;

// ------------------------------------------------------------------
// 1 & 2. Player shots vs Big Core & enemies (PRG $BFE2-$C0CA)
// ------------------------------------------------------------------
for (i = 0; i < 9; i += 1)
{
    s = global.pshot_slot[i];
    if (!instance_exists(s)) continue;

    st = s.s_type;
    ax = min(255, floor(s.x) + global.SHOT_XOFF[st]);
    ay = (floor(s.y) + global.SHOT_YOFF[st]) & 255;
    xwid = global.SHOT_XWID[st];
    consume = false;

    // 1a. Big Core CORE (slot 9, sz=3 -> 16x2 trench, checked BEFORE hull slot 8!)
    if (instance_exists(global.boss_inst) && !global.boss_inst.dying)
    {
        bc = global.boss_inst;
        dx = (ax - floor(bc.x)) & 255;
        dy = (ay - floor(bc.y) - 1) & 255;
        if (dx < xwid && dy < global.EN_SIZEY[3])
        {
            consume = true; // Even Laser is absorbed by Big Core core/hull (PRG $C0B7)
            if (bc.core_state >= 1 && bc.core_state <= 5)
            {
                // PRG $C075-$C08A: Missile deals 2 dmg to sz != 0 multi-HP targets (core is sz=3)
                dmg_amt = 1;
                if (st == global.SHOT_MISSILE) dmg_amt = 2;
                bc.barrier_dmg += dmg_amt;
                // PRG $B92F-$B94F: $B8EF has 6 metasprites (0..5), destroyed at dmg >= 6
                if (bc.barrier_dmg < 6)
                {
                    scr_add_score(500);
                    audio_play_sound(snd_sfx_enemy_explode, 7, false);
                }
                else
                {
                    // All 6 hits landed -> destroy Big Core for +10,000 pts! (PRG $B97A)
                    scr_add_score(10000);
                    bc.dying = true;
                    bc.death_timer = 60;
                    scr_play_bgm(noone, false, 0, 0);
                    audio_play_sound(snd_sfx_boss_explode, 9, false);
                }
            }
            else
            {
                audio_play_sound(snd_sfx_metal_hit, 5, false);
            }
        }
        else
        {
            // 1b. Big Core HULL (slot 8, sz=2 -> 48x48 at boss_y - 20)
            dx = (ax - floor(bc.x)) & 255;
            dy = (ay - floor(bc.y - 20) - 1) & 255;
            if (dx < global.EN_SIZEX[2] && dy < global.EN_SIZEY[2])
            {
                consume = true;
                audio_play_sound(snd_sfx_metal_hit, 4, false);
            }
        }
    }

    // 2. Enemies (reverse order 9..0)
    if (!consume)
    {
        for (j = 9; j >= 0; j -= 1)
        {
            en = global.enemy_slot[j];
            if (!instance_exists(en) || en.is_secret) continue;

            sz = en.size_idx;
            dx = (ax - floor(en.x)) & 255;
            dy = (ay - floor(en.y) - 1) & 255;
            if (dx < xwid && dy < global.EN_SIZEY[sz])
            {
                if (en.hp > 1)
                {
                    // Missile deals 2 dmg to multi-HP sz != 0 targets (PRG $C068)
                    dmg_amt = 1;
                    if (st == global.SHOT_MISSILE && sz != 0) dmg_amt = 2;
                    en.dmg += dmg_amt;
                    consume = true; // Multi-HP absorbs Laser
                    // Note: Hatches switch sprite to red at dmg >= 3 in obj_enemy/Draw.gml
                    // without setting en.is_red (damaged hatches do not drop capsules).
                    if (en.dmg >= en.hp)
                    {
                        scr_kill_enemy(en, false);
                    }
                    else
                    {
                        audio_play_sound(snd_sfx_metal_hit, 5, false);
                    }
                    break;
                }
                else
                {
                    scr_kill_enemy(en, false);
                    // Laser pierces 1-HP enemies! (PRG $C0B2)
                    if (st != global.SHOT_LASER)
                    {
                        consume = true;
                        break;
                    }
                }
            }
        }
    }

    if (consume)
    {
        global.pshot_slot[i] = noone;
        with (s) instance_destroy();
    }
}

// ------------------------------------------------------------------
// Player-centric checks (only while Vic Viper is alive)
// ------------------------------------------------------------------
if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}
pl = global.player_inst;

// 3. Player vs enemies & secret bonuses (PRG $C105-$C134: ax=px+4, ay=py+8)
ax = floor(pl.x) + 4;
ay = floor(pl.y) + 8;
for (j = 9; j >= 0; j -= 1)
{
    en = global.enemy_slot[j];
    if (!instance_exists(en)) continue;
    sz = en.size_idx;
    dx = (ax - floor(en.x)) & 255;
    dy = (ay - floor(en.y) - 1) & 255;
    if (dx < global.EN_SIZEX[sz] && dy < global.EN_SIZEY[sz])
    {
        if (en.is_secret)
        {
            if (en.etype == global.ET_SECRET_5000)
            {
                scr_add_score(5000);
                audio_play_sound(snd_sfx_bonus_1up, 8, false);
                pop = instance_create(en.x, en.y, obj_popup);
                pop.spr = spr_popup_5000;
                pop.timer = 60;
            }
            else if (en.etype == global.ET_SECRET_1UP)
            {
                // PRG $C160: awarded only if thousands digit is even
                td = floor(global.score_val / 1000) mod 10;
                if ((td & 1) == 0)
                {
                    global.lives_val += 1;
                    audio_play_sound(snd_sfx_bonus_1up, 8, false);
                    pop = instance_create(en.x, en.y, obj_popup);
                    pop.spr = spr_popup_1up;
                    pop.timer = 60;
                }
            }
            global.enemy_slot[j] = noone;
            with (en) instance_destroy();
        }
        else
        {
            scr_kill_player(false);
            if (!pl.alive) exit;
        }
    }
}

// 4. Player vs Big Core hull (48x48 at boss_y - 20)
if (instance_exists(global.boss_inst) && !global.boss_inst.dying)
{
    bc = global.boss_inst;
    dx = (ax - floor(bc.x)) & 255;
    dy = (ay - floor(bc.y - 20) - 1) & 255;
    if (dx < global.EN_SIZEX[2] && dy < global.EN_SIZEY[2])
    {
        scr_kill_player(false);
        if (!pl.alive) exit;
    }
}

// 5. Player vs enemy bullets / Big Core lasers (PRG $C20E-$C245)
for (i = 0; i < 10; i += 1)
{
    b = global.bullet_slot[i];
    if (!instance_exists(b)) continue;
    sz = b.bsize;
    dx = (floor(pl.x) + global.EBUL_PXOFF[sz] - floor(b.x)) & 255;
    dy = (floor(pl.y) + global.EBUL_PYOFF[sz] - floor(b.y) - 1) & 255;
    if (dx < global.EBUL_W[sz] && dy < global.EBUL_H[sz])
    {
        global.bullet_slot[i] = noone;
        with (b) instance_destroy();
        scr_kill_player(false);
        if (!pl.alive) exit;
    }
}

// 6. Player vs power-up capsules (16x16 overlap)
with (obj_capsule)
{
    if (instance_exists(pl) && pl.alive)
    {
        dx = (floor(pl.x) + 4 - floor(x)) & 255;
        dy = (floor(pl.y) + 8 - floor(y) - 1) & 255;
        if (dx < 16 && dy < 16)
        {
            if (is_blue)
            {
                // Blue capsule: destroys all normal on-screen enemies (PRG $8920)
                audio_play_sound(snd_sfx_capsule_blue, 7, false);
                for (j = 9; j >= 0; j -= 1)
                {
                    en_clear = global.enemy_slot[j];
                    if (instance_exists(en_clear) && !en_clear.is_secret)
                    {
                        scr_kill_enemy(en_clear, true);
                    }
                }
            }
            else
            {
                scr_powerup_advance();
            }
            instance_destroy();
        }
    }
}

// 7. Player vs terrain bitmap (PRG $C3A3-$C40E: single point, bypasses shield!)
if (pl.alive && scr_tile_solid(pl.x, pl.y) != 0)
{
    scr_kill_player(true);
}
