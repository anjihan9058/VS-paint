--!strict
-- Independent breadth-first reference for the scanline implementation.
local Canvas = require("../src/shared/Canvas")
local Ink = require("../src/shared/Ink")

local function reference(data: buffer, point: number, rgb: number)
	local original = buffer.readu32(data, point * 4)
	if original == rgb then
		return
	end
	local queue = {}
	local function visit(i: number)
		if buffer.readu32(data, i * 4) == original then
			buffer.writeu32(data, 4 * i, rgb)
			table.insert(queue, i)
		end
	end
	visit(point)
	local at = 1
	while at <= #queue do
		local p = queue[at]
		if p % 128 > 0 then
			visit(p - 1)
		end
		if p % 128 < 127 then
			visit(p + 1)
		end
		if p >= 128 then
			visit(p - 128)
		end
		if p < 16256 then
			visit(p + 128)
		end
		at += 1
	end
end

return function()
	local board = Canvas.new()
	local base = Ink.rgb(45, 90, 160)
	Canvas.apply(board, { kind = "fill", color = base, points = { 16383 } })
	Canvas.apply(board, { kind = "shape", tool = "ellipse", color = Ink.white, size = 2, points = { 12, 15489 } })
	Canvas.apply(board, { kind = "shape", tool = "star", color = 0, size = 1, points = { 1281, 16383 } })
	Canvas.apply(board, { kind = "shape", tool = "line", color = 0, size = 1, points = { 127, 16256 } })
	local expected = buffer.fromstring(buffer.tostring(board.layers[1].pixels))
	for i, p in ipairs({ 0, 127, 16383, 16256, 500, 1111, 3942, 8191, 8128, 128, 14301, 383 }) do
		local color = Ink.rgb(i * 12, i * 20, 30)
		reference(expected, p, Ink.opaque + color)
		Canvas.apply(board, { kind = "fill", color = color, points = { p } })
		assert(buffer.tostring(board.pixels) == buffer.tostring(expected))
	end
	-- A stroke crossing an existing opaque background must update
	-- the same cached pixels on both sides of a mid-stroke acknowledgement.
	local snapshot = buffer.tostring(board.pixels)
	Canvas.apply(board, { kind = "start", tool = "pen", size = 6, alpha = 128, color = 0, points = { 0, 100 } })
	local other = Canvas.clone(board)
	for _, sheet in ipairs({ board, other }) do
		Canvas.apply(sheet, { kind = "drag", points = { 5000, 0 } })
		Canvas.apply(sheet, { kind = "finish" })
	end
	assert(buffer.tostring(board.pixels) == buffer.tostring(other.pixels))
	Canvas.apply(other, { kind = "undo" })
	assert(buffer.tostring(other.pixels) == snapshot and buffer.tostring(board.pixels) ~= snapshot)
end
