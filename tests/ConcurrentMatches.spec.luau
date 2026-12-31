--!strict
local Queue = require("../src/server/QueueService")
local Match = require("../src/server/MatchService")
local Canvas = require("../src/server/CanvasService")
local Math = require("../src/shared/CanvasMath")
local Codec = require("../src/shared/ArtworkCodec")

return function()
	local q = Queue.new()
	local rounds = {}
	for id = 1, 24 do
		local mode = if id <= 12 then 2 else 4
		assert(Queue.join(q, id, mode, 0))
		local ids = Queue.take(q, mode, function(_a, _b)
			return true
		end)
		if ids then
			local m = Match.new(ids, tostring(id), if mode == 2 then 1 else 3, 0, function(i)
				return math.max(1, i - 1)
			end)
			for _, uid in ipairs(ids) do
				m.boards[uid] = Canvas.new(mode, { fine = false, paint = false }, 0)
				assert(not Canvas.eligible(m.boards[uid]))
			end
			table.insert(rounds, m)
		end
	end
	assert(#rounds == 9)
	for _, m in ipairs(rounds) do
		assert(Match.advance(m, 3))
	end
	for batch = 1, 20 do
		for _, m in ipairs(rounds) do
			for _, id in ipairs(m.participants) do
				local color = 2 + (id - 1) % 23
				local pos = (batch - 1) * 256
				local cmd = { kind = "start", points = { pos, pos + 127 }, tool = "pen", size = 2, color = color }
				local ops = { cmd, { kind = "finish" } }
				assert(Canvas.receive(m.boards[id], 3 + batch / 10, m.deadline, batch, ops) == "")
				assert(Match.view(m, id).pixels == nil)
			end
		end
	end
	for _, m in ipairs(rounds) do
		local pieces = {}
		assert(Match.advance(m, 28) == (m.mode == 2))
		if m.mode == 4 then
			assert(Match.advance(m, 63))
		end
		assert(Match.advance(m, 64) and m.state == "Reveal")
		for i, id in ipairs(m.participants) do
			assert(Canvas.eligible(m.boards[id]))
			pieces[i] = m.boards[id].board.pixels
		end
		local raw = Math.compose(m.mode, pieces)
		local copy = assert(Codec.decode(Codec.encode(raw)))
		for i, id in ipairs(m.participants) do
			local r = Math.region(m.mode, i)
			assert(buffer.readu32(copy, (256 * r.y + r.x) * 4) == 0xFF000002 + (id - 1) % 23)
			assert(buffer.readu32(copy, (256 * (r.y + 41) + r.x) * 4) == 0xFFFFFFFF)
		end
	end
end
