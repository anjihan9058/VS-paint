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
	denied({ { kind = "fill", color = 25, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "pen", size = 1, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "diamond", size = 4, points = { 0 } } })
	denied({ { kind = "start", color = 2, tool = "pen", size = 2, points = table.create(49, 0) } })
	for _, value in ipairs({ -1, 1, 64, 8192, 0.1, 0 / 0, math.huge, false, "0", {} }) do
		denied({ { kind = "fill", color = 4, points = { value } } })
	end
	local tiny = { kind = "start", points = { 4095 }, color = 36, size = 1, tool = "pen" }
	assert(CanvasService.receive(pass, 1, 2, 1, { tiny, stop }) == "")
	assert(buffer.readu8(pass.board.pixels, 4095) == 36)
	assert(not Validate.batch(pass.board, pass.rights, { { kind = "fill", color = 2, points = { 4096 } } }))
	assert(CanvasService.receive(free, 1, 2, 1, { first, first }) == "order")
	assert(free.seq == 0 and buffer.readu8(free.board.pixels, 0) == 1)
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

	-- A drawing on a painted background counts. Fills alone leave one colour and do not.
	local painted = CanvasService.new(4, { fine = false, paint = false }, 0)
	local function send(seq: number, batch: any)
		assert(CanvasService.receive(painted, seq, 45, seq, batch) == "")
	end
	send(1, { { kind = "fill", color = 10, points = { 0 } } })
	send(2, { { kind = "fill", color = 12, points = { 0 } } })
	assert(not CanvasService.eligible(painted))
	send(3, {
		{ kind = "start", color = 2, tool = "pen", size = 8, points = { 1300 } },
		{ kind = "drag", points = { 2600 } },
		stop,
	})
	assert(CanvasService.eligible(painted))
end
