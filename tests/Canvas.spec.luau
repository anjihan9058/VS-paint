--!strict
local Canvas = require("../src/shared/Canvas")

return function()
	local board = Canvas.new(128)
	local function stroke(x: number, c: number)
		Canvas.apply(board, { kind = "start", tool = "pen", color = c, size = 2, points = { x } }, 2)
		Canvas.apply(board, { kind = "drag", points = { 126 * 64 + x } }, 2)
		Canvas.apply(board, { kind = "finish" }, 2)
	end
	stroke(32, 2)
	assert(#board.undo == 1)
	Canvas.apply(board, { kind = "fill", color = 4, points = { 0 } }, 2)
	for y = 0, 127 do
		for x = 0, 63 do
			local expected = if x < 32 then 4 elseif x < 34 then 2 else 1
			assert(buffer.readu8(board.pixels, y * 64 + x) == expected)
		end
	end
	local other = Canvas.clone(board)
	Canvas.apply(board, { kind = "undo" }, 2)
	assert(buffer.readu8(board.pixels, 0) == 1 and buffer.readu8(other.pixels, 0) == 4)
	Canvas.apply(board, { kind = "redo" }, 2)
	assert(buffer.readu8(board.pixels, 0) == 4)
	Canvas.apply(board, { kind = "undo" }, 2)
	for i = 1, 40 do
		stroke(62, 2 + i % 2)
	end
	assert(#board.undo == 30 and #board.redo == 0)
	Canvas.apply(board, { kind = "start", tool = "eraser", color = 2, size = 8, points = { 8126 } }, 2)
	Canvas.apply(board, { kind = "finish" }, 2)
	assert(buffer.readu8(board.pixels, 8191) == 1)
end
