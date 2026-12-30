--[[
	TMNT II: The Arcade Game (NES) - Title cursor SFX capture for FCEUX

	Run with:
		fceux --sound 1 --soundrate 44100 --soundq 2 \
		      --soundrecord cursor_full.wav \
		      --loadlua capture_cursor_sfx.lua \
		      "Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"

	Power-on sequence: frames 1-263 copyright (silent), frames 264-523 title.
	On the title screen, pressing START moves the turtle-head cursor from
	"1 TURTLE" to "2 TURTLES" and plays the cursor movement sound effect.
	This script waits for the title, waits 30 frames of silence, then presses
	START once and records ~1 second of audio before calling emu.quit()
	(to finalize the WAV header).

	Output: cursor_full.wav (44100 Hz, mono, 16-bit PCM) and cursor_sfx.log
	with the exact FCEUX emu.framecount() of the button press.
]]

local log = assert(io.open("cursor_sfx.log", "w"))

local function on_title()
	local r1, g1, b1 = emu.getscreenpixel(98, 33, true)
	local r2, g2, b2 = emu.getscreenpixel(60, 100, true)
	local r3, g3, b3 = emu.getscreenpixel(77, 174, true)
	return (b1 > 100 and b1 > r1 + 50)      -- dark blue ULTRA speed line
		and (r2 > 180 and g2 < 100)          -- red-orange ARCADE GAME
		and (g3 > 100 and g3 > b3 + 30)      -- green turtle cursor
end

local pressed = false
for n = 1, 1000 do
	emu.frameadvance()
	if not pressed and on_title() then
		-- Let the title settle: 30 frames of digital silence before the input.
		for k = 1, 30 do emu.frameadvance() end
		log:write("sfx_frame=" .. emu.framecount() .. "\n")
		log:flush()
		for k = 1, 3 do
			joypad.set(1, { start = true })
			emu.frameadvance()
		end
		joypad.set(1, {})
		-- The cursor SFX lasts ~0.89 s (~54 NES frames); record 1.5 s total.
		for k = 1, 90 do emu.frameadvance() end
		pressed = true
		break
	end
end

log:close()
if not pressed then print("ERROR: title screen not detected") end
emu.quit()
