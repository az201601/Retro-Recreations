-- extract_audio.lua
-- Isolated single-sound recorder for Gradius (USA).nes.
-- Usage:
--   ./tools/emu/fceux --quiet --soundq 2 --soundrate 44100 \
--       --soundrecord <raw.wav> --loadlua tools/extract_audio.lua \
--       --luaargs "<hex_id>,<budget_frames>" "Gradius (USA).nes"
--
-- Gradius plays no audio on the title screen. We boot 25 frames, replace
-- $80BE (main state machine called by NMI after $ED02) with JMP $0300
-- pointing at a self-disarming stub (LDA #id; JSR $EC1E; LDA #$60; STA $0300; RTS),
-- settle for 15 frames, trigger the target sound ID, and trace Konami sound
-- driver RAM ($B0-$F3) to report exact start, stop, and loop frame indices.

local raw_arg = (type(arg) == "table" and arg[1]) or (type(arg) == "string" and arg) or ""
local parts = {}
for tok in string.gmatch(raw_arg, "([^,]+)") do
    parts[#parts + 1] = tok
end
local snd_id = tonumber(parts[1] or "0", 16)
local max_frames = tonumber(parts[2] or "200")

-- Let RESET complete and enable NMI (title screen is completely silent)
for _ = 1, 25 do emu.frameadvance() end

memory.writebyte(0x0300, 0x60)
rom.writebyte(0x80BE - 0x8000 + 16, 0x4C)
rom.writebyte(0x80BF - 0x8000 + 16, 0x00)
rom.writebyte(0x80C0 - 0x8000 + 16, 0x03)

local function arm(id)
    local code = {0xA9, id, 0x20, 0x1E, 0xEC, 0xA9, 0x60, 0x8D, 0x00, 0x03, 0x60}
    for i = 2, #code do memory.writebyte(0x0300 + i - 1, code[i]) end
    memory.writebyte(0x0300, code[1])
end

-- Silence all 4 channels and ensure pause flag $15 = 0
memory.writebyte(0x15, 0)
arm(0xFC)
for _ = 1, 15 do emu.frameadvance() end
for a = 0xB0, 0xF3 do memory.writebyte(a, 0) end
for _ = 1, 5 do emu.frameadvance() end

local trigger_fc = emu.framecount()
arm(snd_id)

local seen = {}
local cur_f = -1
local start_f, sound_start_f, stop_f, loop_s, loop_e

-- Record the exact first frame where $ED02 ticks an already-active channel.
-- Because $80BE runs after $ED02 on the trigger frame (start_f = 0), $EC1E only
-- writes silent init registers on frame 0 and audio actually begins on frame 1.
memory.registerexec(0xED02, function()
    if cur_f >= 0 and not sound_start_f then
        local active = (memory.readbyte(0xB2) ~= 0) or (memory.readbyte(0xC3) ~= 0)
                    or (memory.readbyte(0xD4) ~= 0) or (memory.readbyte(0xE5) ~= 0)
        if active then sound_start_f = cur_f end
    end
end)

for f = 0, max_frames do
    cur_f = f
    emu.frameadvance()
    local active = (memory.readbyte(0xB2) ~= 0) or (memory.readbyte(0xC3) ~= 0)
                or (memory.readbyte(0xD4) ~= 0) or (memory.readbyte(0xE5) ~= 0)
    if active and not start_f then start_f = f end
    if start_f and not active and not stop_f then stop_f = f end
    if active and not loop_s then
        local st = memory.readbyterange(0xB0, 0x44)
        if seen[st] then
            loop_s, loop_e = seen[st], f
        else
            seen[st] = f
        end
    end
end

print(string.format("PLAY_OK id=%02X trig=%d start=%s sound_start=%s stop=%s loop_s=%s loop_e=%s",
    snd_id, trigger_fc, tostring(start_f), tostring(sound_start_f), tostring(stop_f), tostring(loop_s), tostring(loop_e)))
emu.exit()
