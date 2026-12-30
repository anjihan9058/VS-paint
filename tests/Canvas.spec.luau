--!strict
local Canvas = require("../src/shared/Canvas")

return function()
	local board = Canvas.new()
	local function stroke(x: number, c: number)
		Canvas.apply(board, { kind = "start", tool = "pen", color = c, size = 2, points = { x } })
		Canvas.apply(board, { kind = "drag", points = { 127 * 128 + x } })
		Canvas.apply(board, { kind = "finish" })
	end
	stroke(32, 2)
	assert(#board.undo == 1)
	Canvas.apply(board, { kind = "fill", color = 4, points = { 0 } })
	for y = 0, 127 do
		for x = 0, 127 do
			local expected = if x < 32 then 4 elseif x < 34 then 2 else 0xFFFFFF
			assert(buffer.readu32(board.pixels, (y * 128 + x) * 4) == 0xFF000000 + expected)
		end
	end
	local other = Canvas.clone(board)
	Canvas.apply(board, { kind = "undo" })
	assert(buffer.readu32(board.pixels, 0) == 0xFFFFFFFF and buffer.readu32(other.pixels, 0) == 0xFF000004)
	Canvas.apply(board, { kind = "redo" })
	assert(buffer.readu32(board.pixels, 0) == 0xFF000004)
	Canvas.apply(board, { kind = "undo" })
	for i = 1, 40 do
		stroke(126, 2 + i % 2)
	end
	assert(#board.undo == 30 and #board.redo == 0)
	Canvas.apply(board, { kind = "start", tool = "eraser", color = 2, size = 8, points = { 16383 } })
	Canvas.apply(board, { kind = "finish" })
	assert(buffer.readu32(board.pixels, 16383 * 4) == 0xFFFFFFFF)
end
