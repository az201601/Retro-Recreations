/// scr_collisions_step()
// Step 8 adds player-shot/enemy, player/enemy and secret-bonus checks.
var pl, i, j, sh, en, dx, dy, sx, sy, st, hit, pop, td;

// Player shots versus 1-HP air enemies (ROM slot order 9 down to 0).
for (i = 0; i < global.PSHOT_MAX; i += 1)
{
    sh = global.pshot_slot[i];
    if (!instance_exists(sh)) continue;
    st = sh.s_type;
    sx = floor(sh.x) + 8;
    sy = floor(sh.y) + 8;
    hit = false;
    for (j = global.ENEMY_POOL - 1; j >= 0; j -= 1)
    {
        en = global.enemy_slot[j];
        if (!instance_exists(en) || en.is_secret) continue;
        dx = (sx - floor(en.x)) & 255;
        dy = (sy - floor(en.y) - 1) & 255;
        if (dx < 16 && dy < 16)
        {
            scr_kill_enemy(en, false);
            if (st != global.SHOT_LASER) { hit = true; break; }
        }
    }
    if (hit)
    {
        global.pshot_slot[i] = noone;
        with (sh) instance_destroy();
    }
}

if (!instance_exists(global.player_inst) || !global.player_inst.alive) exit;
pl = global.player_inst;

// Red / blue capsule pickup and blue screen-clear effect.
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
                audio_play_sound(snd_sfx_capsule_blue, 7, false);
                for (j = 0; j < global.ENEMY_POOL; j += 1)
                {
                    en = global.enemy_slot[j];
                    if (instance_exists(en) && !en.is_secret && en.x >= 0 && en.x < 256)
                    {
                        scr_kill_enemy(en, true);
                    }
                }
            }
            else scr_powerup_advance();
            instance_destroy();
        }
    }
}

// Player versus enemies and the two invisible Stage 1 bonus triggers.
for (j = global.ENEMY_POOL - 1; j >= 0; j -= 1)
{
    en = global.enemy_slot[j];
    if (!instance_exists(en)) continue;
    dx = (floor(pl.x) + 4 - floor(en.x)) & 255;
    dy = (floor(pl.y) + 8 - floor(en.y) - 1) & 255;
    if (dx < 16 && dy < 16)
    {
        if (en.is_secret)
        {
            if (en.type == global.ET_SECRET_5000)
            {
                scr_add_score(5000);
                audio_play_sound(snd_sfx_bonus_1up, 8, false);
                pop = instance_create(en.x, en.y, obj_popup); pop.spr = spr_popup_5000;
                with (en) instance_destroy();
            }
            else if (en.type == global.ET_SECRET_1UP)
            {
                td = floor(global.score_val / 1000) mod 10;
                if ((td mod 2) == 0)
                {
                    global.lives_val += 1;
                    audio_play_sound(snd_sfx_bonus_1up, 8, false);
                    pop = instance_create(en.x, en.y, obj_popup); pop.spr = spr_popup_1up;
                    with (en) instance_destroy();
                }
            }
        }
        else
        {
            scr_kill_player(false);
            if (!pl.alive) exit;
        }
    }
}

// Terrain still bypasses Shield.
if (pl.alive && scr_tile_solid(pl.x, pl.y) != 0) scr_kill_player(true);
