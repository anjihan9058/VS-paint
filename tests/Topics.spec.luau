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
	assert(#Topics - Rules.firstFunny + 1 == 608)
	assert(Topics[183] == "왕이 왕관 대신 파인애플을 머리에 쓴다")
	assert(Rules.seconds(78) == 25 and Rules.seconds(601) == 60 and Rules.seconds(602) == 25)
	assert(Rules.storyDue({ 1 }, { [1] = { 602, 603 } }))
	local names = {}
	for topic, name in ipairs(Topics) do
		local key = string.gsub(name, " ", "")
		assert(not names[key], "Repeated theme " .. name)
		names[key] = true
		assert((utf8.len(name) or 99) <= (if Rules.isStory(topic) then 36 else 11))
		if Rules.isStory(topic) then
			assert(Rules.seconds(topic) == 60)
		end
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
		local stories = 0
		for round = 1, 10000 do
			local pool = Rules.pool(mode, random)
			assert(#pool > Config.RecentTopics, "A small pool would repeat themes")
			local topic = Match.topic(ids, recent, pool, random)
			assert(Rules.fits(topic, mode))
			assert(not last[topic] or round - last[topic] > Config.RecentTopics, "Theme came back too soon")
			last[topic] = round
			if Rules.isStory(topic) then
				stories += 1
			end
			local level = Rules.level(topic)
			funny[level] += if topic >= Rules.firstFunny then 1 else 0
			hard += if Rules.level(topic) == "hard" then 1 else 0
		end
		assert(hard > 6200 and hard < 6800 and stories > 3850 and stories < 4400)
		assert(math.abs(funny.easy / (10000 - hard) - 0.80) < 0.025)
		assert(math.abs(funny.hard / hard - 0.97) < 0.015)
		for topic = 1, #Topics do
			assert((last[topic] ~= nil) == Rules.fits(topic, mode), "Theme never came up " .. Topics[topic])
		end
	end

	assert(Rules.storyDue({ 1, 2 }, { [2] = { 2, 54 } }))
	assert(not Rules.storyDue({ 1, 2 }, { [1] = { 1 }, [2] = { 151, 2 } }))
	for _, mode in ipairs({ 2, 4 }) do
		local recent = {}
		local ids = if mode == 2 then { 1, 2 } else { 1, 2, 3, 4 }
		local gap = 0
		for _ = 1, 350 do
			local due = Rules.storyDue(ids, recent)
			local pool = Rules.pool(mode, random, due)
			local picked = Match.topic(ids, recent, pool, random)
			gap = if Rules.isStory(picked) then 0 else gap + 1
			assert(gap <= 2 and (not due or Rules.seconds(picked) == 60))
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
