-- dump_stage1_map.lua
-- Reproducibly captures Stage 1 nametable tiles, attributes, 2-bit collision
-- bitmap ($0500-$06FF), logical CHR bank ($2D), and palette RAM for columns
-- 0..479 (3840x240), plus reference screenshots for pixel verification.
--
-- Usage:
--   ./tools/emu/fceux --quiet --sound 0 --loadlua tools/dump_stage1_map.lua \
--       --luaargs "<out_dir>" "Gradius (USA).nes"

local out_dir = (type(arg) == "table" and arg[1]) or (type(arg) == "string" and arg) or "/tmp/g_re/s1_dump"
if out_dir == "" then out_dir = "/tmp/g_re/s1_dump" end

-- Boot from power-on, press Start, wait until active gameplay ($1B >= $80)
for _ = 1, 180 do emu.frameadvance() end
for _ = 1, 5 do joypad.set(1, {start = true}); emu.frameadvance() end
while memory.readbyte(0x1B) < 0x80 do emu.frameadvance() end

-- Grant invincibility in-memory only (patch $C1D6 kill_player -> RTS)
rom.writebyte(0xC1D6 - 0x8000 + 16, 0x60)

-- Capture initial FCEUX PNG palette screenshot at frame 0 of gameplay
gui.savescreenshotas(out_dir .. "/ref_init.png")

-- Storage for columns 0..479 (3840 px wide)
local MAX_COL = 480
local cols = {}

local function capture_col(col)
    if col < 0 or col >= MAX_COL then return end
    local nt = math.floor(col / 32) % 2
    local cx = col % 32
    local base = 0x2000 + nt * 0x400
    local tiles = {}
    for cy = 0, 29 do
        tiles[cy + 1] = string.char(ppu.readbyte(base + cy * 32 + cx))
    end
    local attrs = {}
    for ay = 0, 7 do
        attrs[ay + 1] = string.char(ppu.readbyte(base + 0x3C0 + ay * 8 + math.floor(cx / 4)))
    end
    local cbytes = memory.readbyterange(0x0500 + nt * 0x100 + cx * 8, 8)
    local s2d = memory.readbyte(0x2D)
    local sc = memory.readbyte(0x3E) + memory.readbyte(0x3F) * 256
    -- Record whether boss palette blackout is active (BG pal 2/3 == $0F)
    local boss_black = (ppu.readbyte(0x3F09) == 0x0F and ppu.readbyte(0x3F0D) == 0x0F) and 1 or 0
    cols[col] = string.char(s2d, boss_black) .. table.concat(tiles) .. table.concat(attrs) .. cbytes
end

-- Dump initial visible + buffered columns 0..31 at Stage 1 start
for c = 0, 31 do capture_col(c) end
local last_col = 31

-- Save Stage 1 initial palette and HUD nametable rows 26..29
local meta = assert(io.open(out_dir .. "/stage1_meta.bin", "wb"))
meta:write(ppu.readbyterange(0x3F00, 32))
meta:write(ppu.readbyterange(0x2000 + 26 * 32, 4 * 32))
meta:write(ppu.readbyterange(0x23F0, 16))
meta:close()

-- Reference screenshot scroll targets (BG only for exact tilemap verification)
local ref_targets = {
    [0x0080] = false,
    [0x0400] = false,
    [0x0600] = false,
    [0x0900] = false,
    [0x0C00] = false,
    [0x0D00] = false,
}
-- Keep sprites visible on ref_volcano and ref_boss for visual comparison
local captured_boss_full = false
local boss_frames = 0
local saved_boss_pal = false

-- Also log first boss palette
local boss_pal_file = assert(io.open(out_dir .. "/boss_pal.bin", "wb"))

for step = 1, 14000 do
    local s19 = memory.readbyte(0x19)
    local s1b = memory.readbyte(0x1B)
    local sc = memory.readbyte(0x3E) + memory.readbyte(0x3F) * 256
    if s19 >= 1 then break end

    -- Capture right-edge buffered column (scroll + 240 is safely written & inside collision bitmap)
    local target_col = math.floor((sc + 240) / 8)
    while last_col < target_col and last_col < MAX_COL - 1 do
        last_col = last_col + 1
        capture_col(last_col)
    end

    if sc == 0x0D00 and s1b == 0x85 then
        if not saved_boss_pal and ppu.readbyte(0x3F09) == 0x0F then
            boss_pal_file:write(ppu.readbyterange(0x3F00, 32))
            saved_boss_pal = true
        end
        boss_frames = boss_frames + 1
        if boss_frames == 200 and not captured_boss_full then
            captured_boss_full = true
            gui.savescreenshotas(out_dir .. "/ref_boss_full.png")
        end
    end

    -- Capture reference screenshot + OAM shadow (256 B) once scroll hits each target
    if ref_targets[sc] == false and (sc ~= 0x0D00 or boss_frames >= 5) then
        ref_targets[sc] = true
        local oam1 = memory.readbyterange(0x0200, 256)
        local sc2 = memory.readbyte(0x3E) + memory.readbyte(0x3F) * 256
        emu.frameadvance()
        local oam2 = memory.readbyterange(0x0200, 256)
        gui.savescreenshotas(string.format("%s/ref_bg_%04X.png", out_dir, sc2))
        local of = assert(io.open(string.format("%s/ref_bg_%04X.oam", out_dir, sc2), "wb"))
        of:write(oam1)
        of:write(oam2)
        of:close()
        local tc2 = math.floor((memory.readbyte(0x3E) + memory.readbyte(0x3F) * 256 + 240) / 8)
        while last_col < tc2 and last_col < MAX_COL - 1 do
            last_col = last_col + 1
            capture_col(last_col)
        end
    else
        emu.frameadvance()
    end
end
boss_pal_file:close()

-- Fill any remaining columns up to MAX_COL-1 from the repeating boss starfield nametable
for c = last_col + 1, MAX_COL - 1 do
    capture_col(c)
end

-- Write packed binary (480 records * 48 bytes = 23040 bytes)
-- Record: [s2d(1), boss_black(1), tiles(30), attrs(8), collision(8)]
local out = assert(io.open(out_dir .. "/stage1_cols.bin", "wb"))
local count = 0
for c = 0, MAX_COL - 1 do
    local rec = cols[c]
    if rec and #rec == 48 then
        out:write(rec)
        count = count + 1
    else
        out:write(string.rep("\0", 48))
    end
end
out:close()
print(string.format("DUMP_OK cols=%d last_col=%d", count, last_col))
emu.exit()
