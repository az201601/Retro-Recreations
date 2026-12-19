/// scr_enemies_step()
// Updates the Step 8 basic air enemies using ROM per-frame motion/animation.
var i, en, pl, limit_y;
pl = global.player_inst;
for (i = 0; i < global.ENEMY_POOL; i += 1)
{
    en = global.enemy_slot[i];
    if (!instance_exists(en) || en.is_secret) continue;

    en.anim_timer -= 1;
    if (en.anim_timer <= 0)
    {
        en.anim_timer = 7;
        if (en.type == global.ET_RUGAL) en.frame_idx = (en.frame_idx + 1) mod 3;
        else en.frame_idx = (en.frame_idx + 1) mod 4;
    }

    if (en.type == global.ET_GARUN)
    {
        en.x += en.vx; en.y += en.vy; en.vy += en.grav;
    }
    else if (en.type == global.ET_FAN)
    {
        if (en.phase == 0)
        {
            en.x += en.vx;
            if (en.x < 96) { en.phase = 1; en.timer = 20; en.vx = 1; en.vy = 2 * en.turn_dir; }
        }
        else if (en.phase == 1)
        {
            en.x += en.vx; en.y += en.vy; en.timer -= 1;
            if (en.timer <= 0) { en.phase = 2; en.timer = 20; en.vy = -2 * en.turn_dir; }
        }
        else if (en.phase == 2)
        {
            en.x += en.vx; en.y += en.vy; en.timer -= 1;
            if (en.timer <= 0) { en.phase = 3; en.vx = 3; en.vy = 0; }
        }
        else en.x += en.vx;
    }
    else if (en.type == global.ET_JUMPER)
    {
        en.x += en.vx; en.y += en.vy; en.vy += en.grav;
        if (en.y < 24) { en.y = 24; en.vy = abs(en.vy); }
        if (en.y > 176) { en.y = 176; en.vy = -abs(en.vy); en.bounce_cnt += 1; }
        if (en.bounce_cnt == 2) en.vx = -en.vx;
    }
    else if (en.type == global.ET_RUGAL)
    {
        if (instance_exists(pl) && pl.alive)
        {
            if (en.y < pl.y - 2) { en.y += 0.5; en.frame_idx = 0; }
            else if (en.y > pl.y + 2) { en.y -= 0.5; en.frame_idx = 1; }
            else { en.frame_idx = 2; en.vx = -2; }
        }
        en.x += en.vx;
    }

    if (en.x < -24 || en.x > 264 || en.y < -24 || en.y > 224)
    {
        global.enemy_slot[i] = noone;
        with (en) instance_destroy();
    }
}
