/// scr_update_rank()
// Exact ROM PRG $9C45-$9C5D difficulty rank calculation ($17).

var r;
r = 0;
if (global.weapon != global.WPN_NORMAL) r += 1;
r += global.options;
if (global.shield_hp > 0) r += 1;
if (global.stage > 0) r += 1;
global.rank = clamp(r, 0, 7);
