/// scr_enemies_step()
// Updates all 10 active Stage 1 enemy slots (reverse 9..0, matching PRG $ADAB-$B750)
// and updates Big Core if active.

var i, en, px, py, has_pl, dx, dy, adx, ady, mdir, sc_dx, off_screen, r_type, r_y;

has_pl = (instance_exists(global.player_inst) && global.player_inst.alive);
if (has_pl)
{
    px = global.player_inst.x;
    py = global.player_inst.y;
}
else
{
    px = 80;
    py = 96;
}

sc_dx = 0;
if (!global.scroll_frozen)
{
    sc_dx = global.SCROLL_SPEED;
}

for (i = 9; i >= 0; i -= 1)
{
    en = global.enemy_slot[i];
    if (!instance_exists(en)) continue;
    off_screen = false;

    switch (en.etype)
    {
        case global.ET_GARUN: // $04: parabolic wave (vx=-2, vy starts +2, grav=0.125 oscillates)
            en.x += en.vx;
            en.y += en.vy;
            if (en.y < 104) en.vy += en.grav;
            else en.vy -= en.grav;
            en.anim_timer -= 1;
            if (en.anim_timer <= 0) { en.anim_timer = 7; en.frame_idx = (en.frame_idx + 1) mod 4; }
            if (en.x < -16 || en.x > 264 || en.y < 4 || en.y > 204) off_screen = true;
            break;

        case global.ET_FAN: // $05: -2 to x<96, vertical loop at (1, +/-2), exit right at +3
            if (en.phase == 0)
            {
                en.x -= 2.0;
                if (en.x < 96)
                {
                    en.phase = 1;
                    en.timer = 20;
                }
            }
            else if (en.phase == 1)
            {
                en.x += 1.0;
                en.y += 2.0 * en.walk_dir;
                en.timer -= 1;
                if (en.timer <= 0)
                {
                    en.phase = 2;
                }
            }
            else
            {
                en.x += 3.0;
            }
            en.anim_timer -= 1;
            if (en.anim_timer <= 0) { en.anim_timer = 7; en.frame_idx = (en.frame_idx + 1) mod 4; }
            if (en.x < -16 || en.x > 260 || en.y < 0 || en.y > 208) off_screen = true;
            break;

        case global.ET_JUMPER: // $06: hops left at -2, flips to +2 on bounce 2 (PRG $B1E5/$B200)
            en.x += en.vx;
            en.y += en.vy;
            en.vy += en.grav;
            if (en.vy > 0 && scr_tile_solid(en.x, en.y + 8) != 0)
            {
                en.vy = -3.0;
                en.bounce_cnt += 1;
                if (en.bounce_cnt < 5 && global.JUMPER_FLIP[en.bounce_cnt] == 1)
                {
                    en.vx = -en.vx; // Reverses on bounce 2 (PRG $B200)
                }
            }
            en.anim_timer -= 1;
            if (en.anim_timer <= 0) { en.anim_timer = 7; en.frame_idx = (en.frame_idx + 1) mod 4; }
            if (en.x < -16 || en.x > 260 || en.y < 4 || en.y > 204) off_screen = true;
            break;

        case global.ET_RUGAL: // $08: vx=-1, tracks player Y +/-0.5, lunges vx=-2 when y==py
            dy = py - en.y;
            if (abs(dy) < 1.0)
            {
                en.vx = -2.0;
                en.vy = 0;
                en.frame_idx = 2; // Level
            }
            else if (dy < 0)
            {
                en.vx = -1.0;
                en.vy = -0.5;
                en.frame_idx = 0; // Up
            }
            else
            {
                en.vx = -1.0;
                en.vy = 0.5;
                en.frame_idx = 1; // Down
            }
            en.x += en.vx;
            en.y += en.vy;
            if (en.x < -16 || en.y < 4 || en.y > 204) off_screen = true;
            break;

        case global.ET_RUSH_FLOOR: // $09: rises 10f then until y<=py, then cruises left -2
            if (en.phase == 0)
            {
                en.x -= sc_dx;
                en.y -= 2.0;
                if (en.timer > 0) en.timer -= 1;
                else if (en.y <= py) en.phase = 1;
            }
            else
            {
                en.x -= 2.0;
            }
            en.anim_timer -= 1;
            if (en.anim_timer <= 0) { en.anim_timer = 4; en.frame_idx = (en.frame_idx + 1) mod 8; }
            en.fire_timer -= 1;
            if (en.fire_timer <= 0)
            {
                en.fire_timer = en.fire_reload;
                scr_fire_enemy_bullet(en.x, en.y, 0, false, 0);
            }
            if (en.x < -16 || en.y < 4 || en.y > 204) off_screen = true;
            break;

        case global.ET_RUSH_CEIL: // $0C: descends 20f then until y>=py, then cruises left -2
            if (en.phase == 0)
            {
                en.x -= sc_dx;
                en.y += 2.0;
                if (en.timer > 0) en.timer -= 1;
                else if (en.y >= py) en.phase = 1;
            }
            else
            {
                en.x -= 2.0;
            }
            en.anim_timer -= 1;
            if (en.anim_timer <= 0) { en.anim_timer = 4; en.frame_idx = (en.frame_idx + 1) mod 8; }
            en.fire_timer -= 1;
            if (en.fire_timer <= 0)
            {
                en.fire_timer = en.fire_reload;
                scr_fire_enemy_bullet(en.x, en.y, 0, false, 0);
            }
            if (en.x < -16 || en.y < 4 || en.y > 204) off_screen = true;
            break;

        case global.ET_VOLCANO_ROCK: // $0A: ballistic arc (PRG $B36F -> $B1E5)
            en.x += en.vx;
            en.y += en.vy;
            en.vy += en.grav;
            if (en.x < 4 || en.x >= 244 || en.y < 8 || en.y >= 196) off_screen = true;
            break;

        case global.ET_HATCH_FLOOR: // $0F: 2 waves of 4 Rush at x<=200 and x<=160, q16f
        case global.ET_HATCH_CEIL:  // $10
            en.x -= sc_dx;
            if (en.hatch_waves == 2 && en.x <= 200 && en.hatch_rem == 0)
            {
                en.hatch_waves = 1;
                en.hatch_rem = 4;
                en.hatch_cooldown = 1;
            }
            else if (en.hatch_waves == 1 && en.x <= 160 && en.hatch_rem == 0)
            {
                en.hatch_waves = 0;
                en.hatch_rem = 4;
                en.hatch_cooldown = 1;
            }
            if (en.hatch_rem > 0)
            {
                en.hatch_cooldown -= 1;
                if (en.hatch_cooldown <= 0)
                {
                    en.hatch_cooldown = 16;
                    en.hatch_rem -= 1;
                    if (en.etype == global.ET_HATCH_FLOOR)
                    {
                        r_type = global.ET_RUSH_FLOOR;
                        r_y = en.y;
                    }
                    else
                    {
                        r_type = global.ET_RUSH_CEIL;
                        r_y = en.y + 8;
                    }
                    scr_spawn_enemy(-1, r_type, 0, en.x + 8, r_y, 0, 0);
                }
            }
            if (en.x < -32) off_screen = true;
            break;

        case global.ET_TURRET_FLOOR: // $11: Dee-01 6 aim frames (0=L-steep,1=L-mid,2=L-low,3=R-steep,4=R-mid,5=R-low)
        case global.ET_TURRET_CEIL:  // $12
            en.x -= sc_dx;
            dx = px - en.x;
            adx = abs(dx);
            if (en.etype == global.ET_TURRET_FLOOR) dy = en.y - py;
            else dy = py - en.y;
            ady = max(0, dy);

            if (dx < 0)
            {
                if (adx < 48) en.frame_idx = 0;
                else if (ady * 2 >= adx) en.frame_idx = 1;
                else en.frame_idx = 2;
                if (en.etype == global.ET_TURRET_FLOOR) mdir = 1; else mdir = 3;
            }
            else
            {
                if (adx < 48) en.frame_idx = 3;
                else if (ady * 2 >= adx) en.frame_idx = 4;
                else en.frame_idx = 5;
                if (en.etype == global.ET_TURRET_FLOOR) mdir = 2; else mdir = 4;
            }
            if (adx < 16)
            {
                if (en.etype == global.ET_TURRET_FLOOR) mdir = 5; else mdir = 8;
            }

            if (en.x >= 16 && en.x <= 240)
            {
                en.fire_timer -= 1;
                if (en.fire_timer <= 0)
                {
                    en.fire_timer = en.fire_reload;
                    scr_fire_enemy_bullet(en.x, en.y, mdir, false, 0);
                }
            }
            if (en.x < -16) off_screen = true;
            break;

        case global.ET_DUCKER_FLOOR: // $07: 7-phase walker (+1 right / 60f fire stop / -2 left)
        case global.ET_DUCKER_CEIL:  // $13
            if (en.phase == 0)
            {
                // Walk right at +1 until near x >= 112 (or player X)
                en.x += 1.0;
                en.frame_idx = 3 + ((global.frame_count >> 3) & 1);
                if (en.x >= 112 || (has_pl && en.x >= px - 16))
                {
                    en.phase = 1;
                    en.timer = 60;
                }
            }
            else if (en.phase == 1)
            {
                // Stop & aim/fire for 60 frames (PRG $B695)
                en.x -= sc_dx;
                if (px >= en.x) { en.frame_idx = 5; if (en.etype == global.ET_DUCKER_FLOOR) mdir = 2; else mdir = 4; }
                else { en.frame_idx = 2; if (en.etype == global.ET_DUCKER_FLOOR) mdir = 1; else mdir = 3; }
                if (en.timer == 30)
                {
                    scr_fire_enemy_bullet(en.x, en.y, mdir, false, 0);
                }
                en.timer -= 1;
                if (en.timer <= 0)
                {
                    en.phase = 2;
                }
            }
            else if (en.phase == 2)
            {
                // Walk right again until x >= 176
                en.x += 1.0;
                en.frame_idx = 3 + ((global.frame_count >> 3) & 1);
                if (en.x >= 176)
                {
                    en.phase = 3;
                    en.timer = 60;
                }
            }
            else if (en.phase == 3)
            {
                // Second 60-frame stop & fire
                en.x -= sc_dx;
                if (px >= en.x) { en.frame_idx = 5; if (en.etype == global.ET_DUCKER_FLOOR) mdir = 2; else mdir = 4; }
                else { en.frame_idx = 2; if (en.etype == global.ET_DUCKER_FLOOR) mdir = 1; else mdir = 3; }
                if (en.timer == 30)
                {
                    scr_fire_enemy_bullet(en.x, en.y, mdir, false, 0);
                }
                en.timer -= 1;
                if (en.timer <= 0)
                {
                    en.phase = 4;
                }
            }
            else
            {
                // Retreat left at -2
                en.x -= 2.0;
                en.frame_idx = ((global.frame_count >> 3) & 1);
            }
            if (en.x < -16 || en.x > 264) off_screen = true;
            break;

        case global.ET_SECRET_1UP:  // $27: scrolls left invisibly until player flies through
        case global.ET_SECRET_5000: // $29
            en.x -= sc_dx;
            if (en.x < -16) off_screen = true;
            break;
    }

    if (off_screen)
    {
        global.enemy_slot[i] = noone;
        with (en) instance_destroy();
    }
}

// Update Big Core boss if present
if (instance_exists(global.boss_inst))
{
    scr_big_core_step();
}
