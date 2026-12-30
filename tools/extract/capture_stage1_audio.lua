--[[
  TMNT II: The Arcade Game (USA) — Scene 1 intro audio capture

  Run with FCEUX audio recording enabled, for example:
    STAGE1_AUDIO_LOG=/tmp/stage1_audio.log fceux --sound 1 \
      --soundrate 44100 --soundq 2 --soundrecord /tmp/stage1_intro_raw.wav \
      --loadlua capture_stage1_audio.lua "<ROM>"

  The script reaches the title and character select, then advances 1200 frames.
  In the default "intro" mode it confirms Leonardo with A; set
  STAGE1_AUDIO_MODE=baseline for a matched no-A pass used to remove the old
  character-select music. The WAV is written by FCEUX; this script writes frame
  landmarks to STAGE1_AUDIO_LOG (default: stage1_audio.log beside this Lua file).

  FCEUX is required for palette- and APU-accurate capture; do not substitute
  JSNES. Use the headless build from build_fceux.sh for a clean WAV finalize.
]]

local log_path = os.getenv("STAGE1_AUDIO_LOG") or "stage1_audio.log"
local log = assert(io.open(log_path, "w"))

local function adv(n)
  for k = 1, n do emu.frameadvance() end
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

local guard = 0
while true do
  adv(1)
  guard = guard + 1
  if on_title() then break end
  if guard > 2000 then
    log:write("ERROR title not reached\n")
    log:close()
    emu.quit()
  end
end
log:write("TITLE frame=" .. emu.framecount() .. "\n")
log:flush()

adv(30)
local start_frame = tap("start")
log:write("START_PRESS frame=" .. start_frame .. "\n")
log:flush()

guard = 0
while not on_char_select() do
  adv(1)
  guard = guard + 1
  if guard > 400 then
    log:write("ERROR char select not reached\n")
    log:close()
    emu.quit()
  end
end
log:write("CHAR_SELECT frame=" .. emu.framecount() .. "\n")
log:flush()

adv(30)
if os.getenv("STAGE1_AUDIO_MODE") == "baseline" then
  -- Advance the same single frame as tap("A") without pressing a button.
  adv(1)
  log:write("BASELINE_FRAME=" .. emu.framecount() .. "\n")
else
  local a_frame = tap("A")
  log:write("A_PRESS frame=" .. a_frame .. "\n")
  log:write("INTRO_START frame=" .. (a_frame + 139) .. "\n")
  log:write("TEXT_START frame=" .. (a_frame + 681) .. "\n")
  log:write("GAMEPLAY_START frame=" .. (a_frame + 958) .. "\n")
end
log:flush()

for i = 1, 1200 do adv(1) end
log:write("END frame=" .. emu.framecount() .. "\n")
log:close()
emu.quit()
