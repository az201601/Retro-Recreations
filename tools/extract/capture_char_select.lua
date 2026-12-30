-- FCEUX Lua: capture matching badge-on/badge-off frames for clean sprites.
-- Run headless with --sound 0 and this script after creating
-- /home/user/tools/work. Then run process_char_select.py with that directory.
-- Outputs are badge1_{leo,mikey,donnie,raph}_{on,off}.ppm and
-- badge2_{on,off}.ppm. Badge top-left positions are (box_x, box_y - 6).

local total = 0
local function adv(n)
  for k = 1, n do emu.frameadvance(); total = total + 1 end
end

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
  return (b1 > 100 and b1 > r1 + 50) and
         (r2 > 180 and g2 < 100) and (g3 > 100 and g3 > b3 + 30)
end

-- The first pixel of the badge's top border is white only while it is visible.
local function badge_visible(x, y)
  local r, g, b = emu.getscreenpixel(x + 1, y, true)
  return r > 200 and g > 200 and b > 200
end

local function badge_pair(tag, x, y)
  while not badge_visible(x, y) do adv(1) end
  dump(tag .. "_on")
  while badge_visible(x, y) do adv(1) end
  dump(tag .. "_off")
end

while true do adv(1); if on_title() then break end end
adv(30)
local title_ss = savestate.create(); savestate.save(title_ss)

-- 1P: visit all four selections from the same stable character-select state.
press("start", 3)
while total < 455 do adv(1) end
local cs1_ss = savestate.create(); savestate.save(cs1_ss)

savestate.load(cs1_ss); adv(2); badge_pair("badge1_leo", 40, 34)
savestate.load(cs1_ss); adv(2); press("right", 2); adv(6)
badge_pair("badge1_mikey", 136, 34)
savestate.load(cs1_ss); adv(2); press("down", 2); adv(6)
badge_pair("badge1_donnie", 40, 130)
savestate.load(cs1_ss); adv(2); press("right", 2); adv(5)
press("down", 2); adv(5); badge_pair("badge1_raph", 136, 130)

-- 2P: the second badge has the same outline, with red instead of blue text.
savestate.load(title_ss); adv(2); press("select", 3); adv(10)
press("start", 3); adv(140)
badge_pair("badge2", 136, 34)
emu.quit()
