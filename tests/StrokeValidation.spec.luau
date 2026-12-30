--!strict
local CanvasService = require("../src/server/CanvasService")
local Validate = require("../src/shared/StrokeValidation")

return function()
	local free = CanvasService.new(2, { fine = false, paint = false }, 0)
	local pass = CanvasService.new(4, { fine = true, paint = true }, 0)
	local first = { kind = "start", points = { 0 }, tool = "pen", size = 2, color = 2 }
	local stop = { kind = "finish" }
	local function denied(batch: any)
		assert(not Validate.batch(free.board, free.rights, batch))
	end
	denied({ first, first })
	denied({ first, { kind = "undo" } })
	denied({ [100] = first })
	denied({ [1] = first, evil = 1 })
	denied({ { kind = "drag", points = { 2 } } })
	denied({ { kind = "undo", color = 9 } })
	denied({ { kind = "fill", color = 0x1000000, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "pen", size = 0, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "pen", size = 25, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "pencil", size = 4, points = { 0 } } })
	denied({ { kind = "shape", color = 2, tool = "box", size = 1, points = { 0 } } })
	denied({ { kind = "shape", color = 2, tool = "pen", size = 1, points = { 0, 3 } } })
	denied({ { kind = "shape", color = 2, tool = "star", size = 1, points = { 0, 3, 7 } } })
	denied({ { kind = "layer", op = "copy", index = 4 } })
	denied({ { kind = "layer", op = "buy", index = 1 } })
	denied({ { kind = "start", color = 2, tool = "marker", size = 24, points = table.create(49, 0) } })
	denied({ { kind = "start", color = 2, tool = "pen", size = 2, points = table.create(49, 0) } })
	for _, value in ipairs({ -1, 16384, 16385, 0.1, 0 / 0, math.huge, false, "0", {} }) do
		denied({ { kind = "fill", color = 4, points = { value } } })
	end
	for _, value in ipairs({ -1, 0, 256, 0.1, 0 / 0, math.huge, false, "2", {} }) do
		denied({ { kind = "fill", color = 4, alpha = value, points = { 0 } } })
	end
	for _, tool in ipairs({ "pen", "marker", "diamond", "eraser" }) do
		assert(
			Validate.batch(
				free.board,
				free.rights,
				{ { kind = "start", points = { 1 }, color = 0, size = 1, tool = tool, alpha = 1 }, stop }
			)
		)
	end
	for _, tool in ipairs({ "line", "box", "ellipse", "star" }) do
		local shape = { kind = "shape", points = { 0, 16383 }, color = 0xFFFFFF, size = 24, tool = tool, alpha = 255 }
		assert(Validate.batch(free.board, free.rights, { shape }))
		denied({ shape, shape })
	end
	local tiny = { kind = "start", points = { 4095 }, color = 36, size = 1, tool = "pen" }
	assert(CanvasService.receive(pass, 1, 2, 1, { tiny, stop }) == "")
	assert(buffer.readu32(pass.board.pixels, 4095 * 4) == 0xFF000024)
	assert(not Validate.batch(pass.board, pass.rights, { { kind = "fill", color = 2, points = { 16384 } } }))
	assert(CanvasService.receive(free, 1, 2, 1, { first, first }) == "order")
	assert(free.seq == 0 and buffer.readu32(free.board.pixels, 0) == 0xFFFFFFFF)
	assert(CanvasService.receive(free, 1, 2, 2, { first }) == "sequence")
	assert(CanvasService.receive(free, 1, 2, 1, { first }) == "")
	assert(CanvasService.receive(free, 1, 2, 1, { first }) == "duplicate")
	assert(not CanvasService.setReady(free, true, 1))
	assert(CanvasService.receive(free, 1, 2, 2, { { kind = "drag", points = { 8126 } }, stop }) == "")
	assert(CanvasService.eligible(free))
	assert(CanvasService.setReady(free, true, 2))
	assert(CanvasService.receive(free, 1, 2, 3, { first }) == "closed")
	assert(CanvasService.setReady(free, false, 2))
	assert(CanvasService.receive(free, 2, 2, 3, { first }) == "closed")
end
