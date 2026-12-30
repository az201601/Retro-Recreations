-- FCEUX Lua: capture character-select graphics (256x240 PPMs).
-- Use FCEUX (never JSNES - red/blue swapped). Run headless with:
--   fceux --sound 0 --loadlua capture_char_select.lua "<ROM>"
-- Outputs (in FCEUX working folder):
--   cs_f480.ppm            Leonardo highlighted, no badge
--   csc_sel1.ppm           Michelangelo highlighted
--   csc_sel3.ppm           Donatello highlighted
--   t3_t3.ppm              Raphael highlighted
--   c22_after_start2.ppm   2P mode, both badges visible
-- Then: python3 process_char_select.py <workdir> ../../assets/graphics/char_select

local total = 0
local function adv(n) for k = 1, n do emu.frameadvance(); total = total + 1 end end
local function dump(tag)
  local f = io.open("/home/user/tools/work/" .. tag .. ".ppm", "wb")
  f:write("P6\n256 240\n255\n")
  local buf = {}
  for y = 0, 239 do
    for x = 0, 255 do
      local r, g, b = emu.getscreenpixel(x, y, true)
      buf[#buf + 1] = string.char(r % 256, g % 256, b % 256)
    end
  end
  f:write(table.concat(buf)); f:close()
end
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

-- 1P mode: title -> START -> char select
while true do adv(1); if on_title() then break end end
adv(30)
local title_ss = savestate.create(); savestate.save(title_ss)
press("start", 3)
while total < 455 do adv(1) end
local cs_ss = savestate.create(); savestate.save(cs_ss)
dump("cs_f480")
savestate.load(cs_ss); adv(2); press("right", 2); adv(6); dump("csc_sel1")
savestate.load(cs_ss); adv(2); press("down", 2); adv(6); dump("csc_sel3")
savestate.load(cs_ss); adv(2); press("right", 2); adv(5); press("down", 2); adv(5); dump("t3_t3")

-- 2P mode: title -> SELECT (2 TURTLES) -> START -> char select
savestate.load(title_ss); adv(2); press("select", 3); adv(10)
press("start", 3); adv(140)
dump("c22_after_start2")
emu.quit()
