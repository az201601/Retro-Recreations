/// scr_collisions_step()
// Runs exact NES Gradius collision checks (Step 7: capsules and Stage 1 terrain).
// (Player shots vs enemies, enemies/Big Core, and enemy bullets are added in Steps 8-11.)

var pl, dx, dy;

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}

pl = global.player_inst;

// 1. Player vs power-up capsules (PRG $C105-$C1B5: 16x16 unsigned 8-bit wrap AABB)
with (obj_capsule)
{
    if (instance_exists(pl) && pl.alive)
    {
        dx = (floor(pl.x) + 4 - floor(x)) & 255;
        dy = (floor(pl.y) + 8 - floor(y) - 1) & 255; // -1 from 6502 SBC borrow C=0 ($C12E)
        if (dx < 16 && dy < 16)
        {
            if (is_blue)
            {
                // Blue capsule (PRG $C18F): plays $0B and clears all normal on-screen
                // enemies (enemy clear loop is added in Step 8 when obj_enemy arrives).
                audio_play_sound(snd_sfx_capsule_blue, 7, false);
            }
            else
            {
                scr_powerup_advance();
            }
            instance_destroy();
        }
    }
}

// 2. Player vs terrain bitmap (PRG $C3A3-$C40E: single point probe, bypasses shield!)
if (pl.alive && scr_tile_solid(pl.x, pl.y) != 0)
{
    scr_kill_player(true);
}
