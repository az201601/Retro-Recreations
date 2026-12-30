--[[
	TMNT II: The Arcade Game (NES) - Title screen SFX capture for FCEUX

	Run with:
		fceux --sound 1 --soundrate 44100 --soundq 2 \
		      --soundrecord title_sfx_raw.wav \
		      --loadlua capture_cursor_sfx.lua \
		      "Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"

	Power-on sequence: frames 1-263 copyright (silent), frames 264-523 title.
	On the title screen:
	  SELECT  -> moves the turtle-head cursor between "1 TURTLE" and
	             "2 TURTLES" and plays the short cursor movement chirp
	             (~0.45 s). Every SELECT press toggles the cursor and repeats
	             this sound.
	  START   -> confirms the highlighted option and plays the longer
	             confirm chirp (~0.89 s) before the screen transitions.

	This script waits for the title, then triggers SELECT twice and START once,
	logging the exact emu.framecount() of each press to title_sfx.log for
	extract_cursor_sfx.py.

	Output: title_sfx_raw.wav (44100 Hz, mono, 16-bit PCM) and title_sfx.log.
]]

local log = assert(io.open("title_sfx.log", "w"))

local function on_title()
	local r1, g1, b1 = emu.getscreenpixel(98, 33, true)
	local r2, g2, b2 = emu.getscreenpixel(60, 100, true)
	local r3, g3, b3 = emu.getscreenpixel(77, 174, true)
	return (b1 > 100 and b1 > r1 + 50)      -- dark blue ULTRA speed line
		and (r2 > 180 and g2 < 100)          -- red-orange ARCADE GAME
		and (g3 > 100 and g3 > b3 + 30)      -- green turtle cursor
end

local function press(btn, frames)
	for k = 1, frames do
		joypad.set(1, { [btn] = true })
		emu.frameadvance()
	end
	joypad.set(1, {})
end

local started = false
for n = 1, 1000 do
	emu.frameadvance()
	if not started and on_title() then
		-- Let the title settle: 30 frames of digital silence before input.
		for k = 1, 30 do emu.frameadvance() end

		log:write("cursor_frame=" .. emu.framecount() .. "\n")
		log:flush()
		press("select", 3)
		for k = 1, 57 do emu.frameadvance() end

		log:write("cursor2_frame=" .. emu.framecount() .. "\n")
		log:flush()
		press("select", 3)
		for k = 1, 57 do emu.frameadvance() end

		log:write("confirm_frame=" .. emu.framecount() .. "\n")
		log:flush()
		press("start", 3)
		for k = 1, 90 do emu.frameadvance() end

		started = true
		break
	end
end

log:close()
if not started then print("ERROR: title screen not detected") end
emu.quit()
