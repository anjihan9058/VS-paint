--!strict
-- RGB values use the low 24 bits of a little-endian RGBA pixel. Alpha is stored
-- only inside layers. Final canvases can go directly to WritePixelsBuffer.
local Palette = if script then require(script.Parent.Palette) else require("./Palette")
local Ink = {}
Ink.maxSize = 24
Ink.maxLayers = 3
Ink.white = 0xFFFFFF
Ink.opaque = 0xFF000000

function Ink.rgb(r: number, g: number, b: number): number
	return r + g * 256 + b * 65536
end

function Ink.channels(value: number): (number, number, number)
	return value % 256, bit32.extract(value, 8, 8), bit32.extract(value, 16, 8)
end

local colors: { number } = {}
for i, hex in ipairs(Palette) do
	local color = assert(tonumber(hex, 16))
	local b, g, r = Ink.channels(color)
	colors[i] = Ink.rgb(r, g, b)
end
Ink.palette = table.freeze(colors)

-- Straight-alpha source over, rounded once per channel. Both peers run the same code.
function Ink.over(bottom: number, top: number): number
	if top >= Ink.opaque then
		return top
	end
	if top < 0x1000000 then
		return bottom
	end
	if bottom < 0x1000000 then
		return top
	end
	local a = bit32.rshift(top, 24)
	local weight = bit32.rshift(bottom, 24) * (255 - a)
	local sum = a * 255 + weight
	local r, g, b = Ink.channels(top)
	local x, y, z = Ink.channels(bottom)
	return Ink.rgb(
		math.round((r * a * 255 + x * weight) / sum),
		math.round((g * a * 255 + y * weight) / sum),
		math.round((b * a * 255 + z * weight) / sum)
	) + math.round(sum / 255) * 0x1000000
end
return table.freeze(Ink)
