--!strict
local Challenge = require("../src/shared/Challenge")
local Config = require("../src/shared/Config")
local Rules = require("../src/server/ProfileRules")
local Match = require("../src/server/MatchService")
local Catalog = require("../src/shared/Catalog")
local Economy = require("../src/server/Economy")

return function()
	for _, mode in ipairs({ 2, 4 }) do
		for slot = 1, mode do
			local pixels = buffer.create(65536)
			buffer.fill(pixels, 0, 255)
			for id in ipairs(Challenge.goals) do
				assert(Challenge.progress(id, pixels, slot, mode) == 0)
			end
			for i, point in ipairs({ 0, 80, 16384 - 128, 16384 - 10 }) do
				buffer.fill(pixels, point * 4, i + 1, 16)
				assert(Challenge.progress(1, pixels, slot, mode) == i)
				assert(Challenge.progress(2, pixels, slot, mode) == i)
			end
			buffer.fill(pixels, 0, 255, 16)
			assert(Challenge.progress(1, pixels, slot, mode) == 3)
			assert(Challenge.progress(2, pixels, slot, mode) == 3)
			for i, m in ipairs(Challenge.marks(slot, mode)) do
				buffer.writeu32(pixels, (m.y * 128 + m.x) * 4, 0xFF000002)
				assert(Challenge.progress(3, pixels, slot, mode) == i)
			end
		end
	end
	local previous = {}
	local m = { participants = { 1, 0 }, challenge = 1 }
	for _ = 1, 12 do
		local last = previous[1]
		Match.rotateChallenge(m, previous)
		assert(previous[1] ~= last and previous[1] == m.challenge and previous[0] == nil)
	end
	m.participants = { 1, 2, 3, 4 }
	Match.rotateChallenge(m, { 1, 2, 1, 2 })
	assert(m.challenge == 3)
	local p = Rules.make()
	Rules.reward(p, "r1", 4, true)
	Rules.reward(p, "r1", 4, true)
	Rules.reward(p, "r2", 2, false)
	assert(p.coins == 2 * Config.Reward + Config.ChallengeBonus)
	assert(p.stats.completed == 2 and p.stats.challenges == 1 and Rules.valid(p))
	for count = 2, 25 do
		Rules.reward(p, "test" .. count, 2, true)
		assert(Economy.owns(p, Catalog.byId.challenge5, {}) == (count >= 5))
		assert(Economy.owns(p, Catalog.byId.challenge25, {}) == (count >= 25))
	end
end
