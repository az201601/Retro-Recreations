/// scr_fire_enemy_bullet(ex, ey, muzzle_dir, is_boss_laser, custom_vx)
// Fires one enemy projectile into the 10-slot global.bullet_slot[0..9] pool.
// Normal bullets match PRG $BC10-$BCFF (pass-through gate + Chebyshev normalization).
// Big Core lasers pass is_boss_laser = true and custom_vx = -global.BC_LSPD[rank].

var ex, ey, mdir, is_laser, cvx, i, slot, inst, bx, by, px, py, dx, dy, adx, ady, spd, inst_vx, inst_vy;
ex = argument0;
ey = argument1;
mdir = argument2;
is_laser = argument3;
cvx = argument4;

// Find free slot in 0..9
slot = -1;
for (i = 0; i < 10; i += 1)
{
    if (!instance_exists(global.bullet_slot[i]))
    {
        slot = i;
        break;
    }
}
if (slot < 0)
{
    return noone;
}

if (is_laser)
{
    inst = instance_create(ex, ey, obj_enemy_bullet);
    global.bullet_slot[slot] = inst;
    inst.slot = slot;
    inst.bsize = 2; // 22x18 hitbox (PRG $C202/$C206)
    inst.is_laser = true;
    inst.vx = cvx;
    inst.vy = 0;
    inst.depth = -16;
    return inst;
}

if (!instance_exists(global.player_inst) || !global.player_inst.alive)
{
    return noone;
}

// Keep away from edges (PRG $BC10)
if (ex < 16 || ex > 240)
{
    return noone;
}

px = global.player_inst.x;
py = global.player_inst.y;

// Close-range / vertical pass-through gate
if (abs(px - ex) < 16 && abs(py - ey) < 16)
{
    return noone;
}

mdir = clamp(mdir, 0, 8);
bx = ex + global.MUZ_DX[mdir];
by = ey + global.MUZ_DY[mdir];

dx = px - bx;
dy = py - by;
adx = abs(dx);
ady = abs(dy);
if (adx == 0 && ady == 0)
{
    dx = -1;
    adx = 1;
}

// Speed: 1.0 base + 0.5 on loop >= 1 + 0.25 if rank >= 2 (PRG $BC70)
spd = 1.0;
if (global.loop_num > 0) spd += 0.5;
if (global.rank >= 2) spd += 0.25;

// Chebyshev normalization: max(|vx|, |vy|) = spd
if (adx >= ady)
{
    inst_vx = sign(dx) * spd;
    inst_vy = (dy / adx) * spd;
}
else
{
    inst_vx = (dx / ady) * spd;
    inst_vy = sign(dy) * spd;
}

inst = instance_create(bx, by, obj_enemy_bullet);
global.bullet_slot[slot] = inst;
inst.slot = slot;
inst.bsize = 0; // 16x8 hitbox
inst.is_laser = false;
inst.vx = inst_vx;
inst.vy = inst_vy;
inst.depth = -16;
return inst;
