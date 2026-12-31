--!strict
local Queue = require("../src/server/QueueService")
local Match = require("../src/server/MatchService")
local function all(_a: number, _b: number)
	return true
end

return function()
	local queue = Queue.new()
	for id = 1, 24 do
		assert(Queue.join(queue, id, if id <= 12 then 2 else 4, 0))
		assert(not Queue.join(queue, id, 4, 0))
	end
	local rounds = {}
	for _, mode in ipairs({ 2, 4 }) do
		while true do
			local ids = Queue.take(queue, mode, all)
			if not ids then
				break
			end
			local match = Match.new(ids, tostring(#rounds), if mode == 2 then 1 else 3, 0, function(_n)
				return 1
			end)
			table.insert(rounds, match)
			for _, id in ipairs(ids) do
				match.boards[id] = { ready = false, rights = { fine = false, paint = false }, pixels = "secret" }
			end
			for _, id in ipairs(ids) do
				local packet = Match.view(match, id)
				assert(packet.boards == nil and packet.pixels == nil and packet.participants == nil)
				assert(packet.region == match.regions[id])
			end
			assert(not Match.advance(match, 2.999))
			assert(Match.advance(match, 3) and match.state == "Drawing")
			assert(Match.canDraw(match, ids[1], 3) and not Match.canDraw(match, 999, 3))
			local limit = if mode == 2 then 28 else 63
			assert(not Match.canDraw(match, ids[1], limit))
			Match.leave(match, ids[1])
			assert(match.missing and not Match.canDraw(match, ids[1], 5))
			assert(match.boards[ids[1]] == nil and match.state == "Drawing")
			assert(Match.advance(match, limit) and match.state == "Finalizing")
			assert(Match.advance(match, limit + 1) and match.state == "Reveal")
			assert(Match.advance(match, limit + 16) and match.state == "Closed")
		end
	end
	assert(#rounds == 9 and next(queue.byId) == nil)
	for id = 1, 5 do
		assert(Queue.join(queue, id, 4, 0))
	end
	local group = assert(Queue.take(queue, 4, function(id, other)
		return id ~= 1 and other ~= 1
	end))
	assert(group[1] == 2 and queue.byId[1] == 4 and Queue.leave(queue, 1))
	local cancelled = Match.new(group, "cancel", 2, 0, function(n)
		return n
	end)
	Match.leave(cancelled, 2)
	assert(cancelled.state == "Closed")
end
