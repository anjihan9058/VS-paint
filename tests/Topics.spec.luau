--!strict
local Config = require("../src/shared/Config")
local Match = require("../src/server/MatchService")
local Rules = require("../src/shared/TopicRules")
local Topics = require("../src/shared/Topics")

return function()
	-- Saved art keeps the number, so the archived names must not move.
	assert(Topics[1] == "고양이" and Topics[53] == "광대" and Topics[Rules.firstFunny] == "얼굴 있는 산")
	assert(Topics[122] == "무지개 탑 오르기" and Topics[123] == "숟가락과 포크의 춤")
	assert(Rules.seconds(123) == 60 and Rules.fits(123, 2) and not Rules.fits(123, 4))
	local names = {}
	for topic, name in ipairs(Topics) do
		assert(not names[name], "Repeated theme " .. name)
		names[name] = true
		-- Longer names shrink below a readable size in the phone toolbox.
		assert((utf8.len(name) or 99) <= 11, "Theme name is too long " .. name)
		assert(Rules.fits(topic, 2) or Rules.fits(topic, 4))
		assert(Rules.seconds(topic) == if Rules.level(topic) == "easy" then 25 else 60)
	end

	local seed = 11
	local function random(n: number): number
		seed = (seed * 16807) % 2147483647
		return seed % n + 1
	end
	for _, mode in ipairs({ 2, 4 }) do
		local recent = {}
		local ids = if mode == 2 then { 1, 2 } else { 1, 2, 3, 4 }
		local funny, hard, last = { easy = 0, hard = 0 }, 0, {}
		for round = 1, 10000 do
			local pool = Rules.pool(mode, random)
			assert(#pool > Config.RecentTopics, "A small pool would repeat themes")
			local topic = Match.topic(ids, recent, pool, random)
			assert(Rules.fits(topic, mode))
			assert(not last[topic] or round - last[topic] > Config.RecentTopics, "Theme came back too soon")
			last[topic] = round
			local level = Rules.level(topic)
			funny[level] += if topic >= Rules.firstFunny then 1 else 0
			hard += if Rules.level(topic) == "hard" then 1 else 0
		end
		assert(hard > 4700 and hard < 5300)
		assert(math.abs(funny.easy / (10000 - hard) - 0.40) < 0.025)
		assert(math.abs(funny.hard / hard - 0.95) < 0.015)
		for topic = 1, #Topics do
			assert((last[topic] ~= nil) == Rules.fits(topic, mode), "Theme never came up " .. Topics[topic])
		end
	end

	-- The clock follows the theme, not the party size.
	for _, ids in ipairs({ { 1, 2 }, { 1, 2, 3, 4 } }) do
		for topic, seconds in pairs({ [1] = 25, [3] = 60 }) do
			local match = Match.new(ids, "clock", topic, 0, function(n)
				return n
			end)
			assert(Match.advance(match, Config.Prepare) and match.state == "Drawing")
			assert(match.deadline == Config.Prepare + seconds)
		end
	end
end
