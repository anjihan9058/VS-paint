--!strict
local Artist = require("../src/shared/BotArtist")
local Canvas = require("../src/shared/Canvas")
local Match = require("../src/server/MatchService")
local Sketches = require("../src/shared/BotSketches")
local Topics = require("../src/shared/Topics")
local Stories = require("../src/shared/StorySketches")
local Rules = require("../src/shared/TopicRules")
local Validate = require("../src/shared/StrokeValidation")

local Quick = require("../src/shared/QuickTopics")
return function()
	for i, item in ipairs(Quick.items) do
		local id = Quick.first + i - 1
		assert(Sketches[item.base] and Topics[id] == item.title and Rules.seconds(id) == 25)
		assert(Rules.fits(id, 2) and Rules.fits(id, 4))
	end
	assert(
		#Sketches + 1 == Stories.first
			and Rules.firstStory == Stories.first
			and Stories.last + #require("../src/shared/ScenePairs") == Quick.first - 1
	)
	local seen = {}
	for _, pair in ipairs(require("../src/shared/ScenePairs")) do
		assert(Sketches[pair.left] and Sketches[pair.right] and pair.left ~= pair.right)
		local key = math.min(pair.left, pair.right) * 1000 + math.max(pair.left, pair.right)
		assert(not seen[key], pair.title)
		seen[key] = true
	end
	for topic = Stories.first, #Topics do
		for slot = 1, 2 do
			local picture = Artist.quizTile(topic, slot, function()
				return 0.5
			end)
			local ink = 0
			for i = 0, 16383 do
				local c = buffer.readu32(picture, i * 4)
				if c ~= 0xFFFFFFFF then
					ink += 1
				end
			end
			assert(ink > 360 and ink < 15000, "Unreadable quiz half " .. topic)
		end
	end
	local seed = 7
	local function random(): number
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	for topic = 1, #Topics do
		for _, mode in ipairs({ 2, 4 }) do
			for slot = 1, mode do
				local h = if mode == 2 then 128 else 64
				local piece = Artist.draw(topic, mode, slot, random)
				assert(buffer.len(piece) == 64 * h)
				local ink = 0
				for y = 0, h - 1 do
					for x = 0, 63 do
						local color = buffer.readu8(piece, y * 64 + x)
						assert(color >= 1 and color <= 24, "Bots use the free palette")
						assert(color == buffer.readu8(piece, (y - y % 2) * 64 + x - x % 2), "Bots use 2x2 pixels")
						if color ~= 1 then
							ink += 1
						end
					end
				end
				assert(ink > 40, "Empty bot sketch " .. topic)
				if topic == 1 then
					local enlarged = Artist.tile(topic, mode, slot, random)
					assert(buffer.len(enlarged) == 128 * 128 * 4)
					local visible = false
					for off = 0, buffer.len(enlarged) - 4, 4 do
						local rgb = buffer.readu32(enlarged, off)
						assert(rgb >= 0xFF000000)
						if rgb ~= 0xFFFFFFFF then
							visible = true
						end
					end
					assert(visible)
				end
			end
		end
	end

	-- The dance bot never omits the partner-facing arm and never reads a human board.
	for _ = 1, 20 do
		for side = 1, 2 do
			local edge = if side == 1 then 63 else 0
			local dance = Artist.draw(123, 2, side, random)
			local hand = false
			for y = 66, 73 do
				hand = hand or buffer.readu8(dance, y * 64 + edge) == 2
			end
			assert(hand, "Missing dance partner's hand")
		end
	end
	for _, mode in ipairs({ 2, 4 }) do
		local match = Match.withBots({ 77 }, mode, "bots", 1, 0, function(n)
			return n
		end)
		match.boards[77] = { ready = false, rights = {} }
		assert(match.mode == mode and #match.participants == mode)
		local packet = Match.view(match, 77)
		assert(packet.bots and not packet.missing and packet.remaining == 1)
		match.boards[77].ready = true
		local active, ready = Match.count(match)
		assert(active == 1 and ready == 1)
		Match.leave(match, 77)
		assert(match.state == "Closed")
	end

	local recent = {}
	local last = 0
	for _ = 1, 40 do
		local topic = Match.topic({ 1, 2 }, recent, { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }, function(_n)
			return 1
		end)
		assert(topic ~= last)
		last = topic
	end
	assert(Match.topic({ 3 }, { [3] = { 1 } }, { 1 }, function(_n)
		return 1
	end) == 1)

	local board = Canvas.new()
	Canvas.apply(board, { kind = "fill", color = 8, points = { 0 } })
	assert(Validate.batch(board, {}, { { kind = "clear" } }))
	assert(not Validate.batch(board, {}, { { kind = "clear", color = 3 } }))
	Canvas.apply(board, { kind = "clear" })
	assert(buffer.readu32(board.pixels, 396) == 0xFFFFFFFF and #board.undo == 2)
	Canvas.apply(board, { kind = "undo" })
	assert(buffer.readu32(board.pixels, 396) == 0xFF000008)
end
