--[[
	TMNT II: The Arcade Game (NES) - Title screen capture for FCEUX

	Run with:
		fceux --sound 0 --loadlua capture_title.lua "Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"

	Why FCEUX: its PPU/palette output has red and blue in the correct order
	(unlike JSNES, which swaps them). All pixels are read from FCEUX's
	emulated screen buffer via emu.getscreenpixel(), so the captured colours
	are exactly what FCEUX displays.

	Power-on sequence (60.0988 Hz NTSC frames):
	  frames   1 - 263 : copyright / legal text screen (SKIPPED)
	  frames 264 - 523 : title screen (this capture)
	  frames 524 - 574 : black fade
	  frames 575+      : attract/demo gameplay (NOT reproduced)

	We detect the title screen by its pixel signature instead of a fixed frame
	number, so the script is robust to FCEUX version / timing differences.

	Output: title_raw.ppm in the current working directory (256x240, 24-bit).
	Call emu.quit() at the end (custom build helper; in stock FCEUX replace
	with os.exit()).
]]

local OUT = "title_raw.ppm"

local function read_screen()
	local buf = {}
	for y = 0, 239 do
		for x = 0, 255 do
			local r, g, b, p = emu.getscreenpixel(x, y, true)
			buf[#buf + 1] = string.char(r % 256, g % 256, b % 256)
		end
	end
	return table.concat(buf)
end

local function on_title()
	-- Dark-blue speed line of the ULTRA Games logo (36,24,140)
	local r1, g1, b1 = emu.getscreenpixel(98, 33, true)
	-- Red-orange "ARCADE GAME" lettering (216,40,0)
	local r2, g2, b2 = emu.getscreenpixel(60, 100, true)
	-- Green turtle-head cursor (0,148,0 / 76,220,72)
	local r3, g3, b3 = emu.getscreenpixel(77, 174, true)
	return (b1 > 100 and b1 > r1 + 50)
		and (r2 > 180 and g2 < 100)
		and (g3 > 100 and g3 > b3 + 30)
end

local captured = false
for frame = 1, 2000 do
	emu.frameadvance()
	if on_title() then
		-- Wait 2 frames to guarantee a fully settled frame
		emu.frameadvance()
		emu.frameadvance()
		local f = assert(io.open(OUT, "wb"))
		f:write("P6\n256 240\n255\n")
		f:write(read_screen())
		f:close()
		print("Captured TMNT2 title screen at frame " .. frame .. " -> " .. OUT)
		captured = true
		break
	end
end

if not captured then
	print("ERROR: title screen not detected")
end
emu.quit()
