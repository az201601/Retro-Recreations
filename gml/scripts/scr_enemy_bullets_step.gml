/// scr_enemy_bullets_step()
// Moves and culls all 10 enemy projectiles in global.bullet_slot[0..9] (PRG $C2FF-$C350).

var i, b, kill_b;
for (i = 0; i < 10; i += 1)
{
    b = global.bullet_slot[i];
    if (!instance_exists(b)) continue;

    b.x += b.vx;
    b.y += b.vy;

    kill_b = false;
    if (b.x < 2 || b.x >= 252 || b.y < 8 || b.y >= 196)
    {
        kill_b = true;
    }
    else if (!b.is_laser && scr_tile_solid(b.x, b.y + 8) != 0)
    {
        kill_b = true;
    }

    if (kill_b)
    {
        global.bullet_slot[i] = noone;
        with (b) instance_destroy();
    }
}
