/// scr_collisions_step()
// Runs exact NES Gradius collision checks (Step 5: player vs Stage 1 terrain bitmap).
// (Player shots, enemies, Big Core, enemy bullets, and capsules are added in Steps 6-11.)

var pl;

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    exit;
}

pl = global.player_inst;

// Player vs terrain bitmap (PRG $C3A3-$C40E: single point probe, bypasses shield)
if (scr_tile_solid(pl.x, pl.y) != 0)
{
    scr_kill_player(true);
}
