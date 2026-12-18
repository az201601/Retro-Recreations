/// scr_fire_player_weapon(slot, ox, oy, shot_type)
// Spawns one player or Option projectile into the 9-slot ROM pool (PRG $A235-$A27F):
//   Slots 0..2: Primary shot A (0=ship, 1=opt1, 2=opt2)
//   Slots 3..5: Primary shot B / Double diagonal-up (3=ship, 4=opt1, 5=opt2)
//   Slots 6..8: Missile (6=ship, 7=opt1, 8=opt2)

var slot, ox, oy, st, s;
slot = argument0;
ox = argument1;
oy = argument2;
st = argument3;

s = instance_create(ox, oy, obj_player_shot);
global.pshot_slot[slot] = s;
s.slot = slot;
s.s_type = st;
s.depth = -2;
s.on_ground = false;

if (st == global.SHOT_LASER)
{
    s.vx = 12.0; // PRG $A224 ($0C)
    s.vy = 0;
}
else if (st == global.SHOT_DOUBLE)
{
    s.vx = 4.0;  // PRG $A21E
    s.vy = -4.0; // PRG $A213
}
else if (st == global.SHOT_MISSILE)
{
    s.vx = 0.5;  // PRG $A1A6 ($00.$80) while falling
    s.vy = 2.0;  // PRG $A1A4
}
else
{
    s.vx = 7.0;  // PRG $A1F5
    s.vy = 0;
}
