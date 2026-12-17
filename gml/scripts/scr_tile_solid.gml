/// scr_tile_solid(screen_x, screen_y)
// Exact ROM PRG $C3D3-$C40E collision bitmap lookup against Stage 1's 480x8-byte map.
// Returns 0 (empty), 1 or 3 (solid), or 2 (destructible — none present in Stage 1).

var sx, sy, wx, col, row, byte_idx, shift, bval;
sx = floor(argument0);
sy = floor(argument1);

wx = floor(global.scroll_x) + sx + 8;
col = wx >> 3;
if (col < 0 || col >= global.s1_col_cols)
{
    return 0;
}

row = (sy + 20) >> 3;
if (row < 0 || row >= 32)
{
    return 0;
}

byte_idx = row >> 2;
shift = (row & 3) * 2;
bval = global.s1_col[(col * 8) + byte_idx];
return (bval >> shift) & 3;
