--[[
  TMNT II: The Arcade Game (USA) — Scene 1 intro capture

  Run with FCEUX and the ROM. Set STAGE1_CAPTURE_DIR to choose the output
  directory (the default is stage1_capture beside this Lua file):
    STAGE1_CAPTURE_DIR=/tmp/stage1_capture fceux --sound 0 \
      --loadlua capture_stage1.lua "<ROM>"

  The script reaches the title, starts a 1P game, confirms Leonardo, and
  dumps 1001 consecutive frames (A press through A+1000). The output is
  frames.log plus numbered 256x240 PPM frames in that directory.

  FCEUX is required for palette-accurate output; do not substitute JSNES.
]]

local outdir = os.getenv("STAGE1_CAPTURE_DIR") or "stage1_capture"
os.execute("mkdir -p \"" .. outdir .. "\"")
local log = assert(io.open(outdir .. "/frames.log", "w"))
local pos = 0

local function adv(n)
  for k = 1, n do emu.frameadvance() end
end

local function px(x, y)
  local r, g, b = emu.getscreenpixel(x, y, true)
  return string.format("%02x%02x%02x", r % 256, g % 256, b % 256)
end

local function dump(tag)
  local f = assert(io.open(outdir .. "/" .. string.format("f_%04d.ppm", pos), "wb"))
  f:write("P6\n256 240\n255\n")
  local buf = {}
  local nonblack = 0
  for y = 0, 239 do
    for x = 0, 255 do
      local r, g, b = emu.getscreenpixel(x, y, true)
      r = r % 256; g = g % 256; b = b % 256
      if r ~= 0 or g ~= 0 or b ~= 0 then nonblack = nonblack + 1 end
      buf[#buf + 1] = string.char(r, g, b)
    end
  end
  f:write(table.concat(buf)); f:close()
  log:write(string.format("pos=%d frame=%d tag=%s nonblack=%d header=%s center=%s\n",
    pos, emu.framecount(), tag, nonblack, px(60, 28), px(128, 120)))
  log:flush()
  pos = pos + 1
end

local function on_title()
  local r1, g1, b1 = emu.getscreenpixel(98, 33, true)
  local r2, g2, b2 = emu.getscreenpixel(60, 100, true)
  local r3, g3, b3 = emu.getscreenpixel(77, 174, true)
  return (b1 > 100 and b1 > r1 + 50) and
         (r2 > 180 and g2 < 100) and
         (g3 > 100 and g3 > b3 + 30)
end

local function on_char_select()
  local r, g, b = emu.getscreenpixel(60, 28, true)
  return r > 200 and g > 200 and b > 200
end

local function tap(btn)
  joypad.set(1, { [btn] = true })
  adv(1)
  local pressed_frame = emu.framecount()
  joypad.set(1, {})
  return pressed_frame
end

while true do
  adv(1)
  if on_title() then break end
end
log:write("TITLE frame=" .. emu.framecount() .. "\n")
adv(30)
local start_frame = tap("start")
log:write("START_PRESS frame=" .. start_frame .. "\n")

local guard = 0
while not on_char_select() do
  adv(1); guard = guard + 1
  if guard > 400 then
    log:write("ERROR char select not reached\n")
    log:close()
    emu.quit()
  end
end
log:write("CHAR_SELECT frame=" .. emu.framecount() .. "\n")
adv(30)

local a_frame = tap("A")
log:write("A_PRESS frame=" .. a_frame .. "\n")
dump("a_press")
for i = 1, 1000 do
  adv(1)
  dump("after")
end
log:close()
emu.quit()
