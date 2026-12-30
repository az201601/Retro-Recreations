-- FCEUX Lua: capture character-select audio (baseline / move / confirm).
-- Run three times with --soundrecord, changing only the final press:
--   fceux --sound 1 --soundrate 44100 --soundq 2 --soundrecord cs_base.wav \
--         --loadlua capture_char_select_audio.lua "<ROM>"
-- The script reads the "mode" from the WAV filename is NOT possible in Lua,
-- so edit MODE below (0=baseline, 1=move, 2=confirm) and re-run.
-- Then: python3 extract_char_select_audio.py <workdir> ../../assets/audio/char_select
-- (move/confirm are isolated by subtracting the baseline WAV.)

local MODE = 0  -- 0 = baseline (no press), 1 = D-pad move, 2 = A confirm
local total = 0
local function adv(n) for k = 1, n do emu.frameadvance(); total = total + 1 end end
local function press(btn, n)
  for k = 1, n do joypad.set(1, { [btn] = true }); adv(1) end
  joypad.set(1, {})
end
local function on_title()
  local r1, g1, b1 = emu.getscreenpixel(98, 33, true)
  local r2, g2, b2 = emu.getscreenpixel(60, 100, true)
  local r3, g3, b3 = emu.getscreenpixel(77, 174, true)
  return (b1 > 100 and b1 > r1 + 50) and (r2 > 180 and g2 < 100) and (g3 > 100 and g3 > b3 + 30)
end

while true do adv(1); if on_title() then break end end
adv(30)
press("start", 3)
while total < 455 do adv(1) end
while total < 600 do adv(1) end
if MODE == 1 then press("right", 2) end
if MODE == 2 then press("A", 2) end
while total < 1200 do adv(1) end
emu.quit()
