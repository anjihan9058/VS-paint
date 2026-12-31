--!strict
local Q = require("../src/shared/Config").Quiz
local Rules = require("../src/server/QuizRules")
local Profiles = require("../src/server/ProfileRules")
local Topics = require("../src/shared/Topics")
local Net = require("../src/shared/NetContracts")
local function first(_: number): number
	return 1
end

return function()
	assert(Net.Quiz > 0 and Net.QuizState == 0)
	assert(Q.StorySeconds == 60 and Q.StorySeconds == require("../src/shared/Config").Draw.hard)
	local exhausted = Rules.new("reported", {})
	local themes = require("../src/shared/TopicRules")
	for i = 1, themes.firstFunny - 1 do
		exhausted.used[i] = true
	end
	local alternative = Rules.bot(exhausted, first)
	assert(alternative >= themes.firstFunny and themes.fits(alternative, 2))
	local round = Rules.new("test", { 1, 2 })
	local p = Profiles.make()
	local stamp = Rules.day(0)
	assert(Rules.day(53999) == stamp and Rules.day(54000) == stamp + 1)
	assert(Rules.pay(p, round, stamp) ~= "ok" and p.coins == 0)
	for i = 1, Q.Count do
		local topic = Rules.bot(round, first)
		assert(not round.used[topic] and topic ~= 1 and topic ~= 2)
		local key = "question" .. i
		Rules.ask(round, topic, "bot", key, 20)
		local view = Rules.view(round)
		assert(view.choices == nil and view.answer == nil and view.topic == nil and view.picked == nil)
		assert(view.hint ~= Topics[topic] and view.duration == Q.StorySeconds)
		assert(not Rules.pick(round, "stale", Topics[topic], 21))
		for _, bad in ipairs({ 0, 4, math.huge, "", "  ", "\255", {}, false, string.rep("x", 241) }) do
			assert(not Rules.pick(round, key, bad, 21))
		end
		local compact = string.gsub(Topics[topic], " ", "")
		assert(Rules.pick(round, key, compact, 21))
		assert(not Rules.pick(round, key, compact, 22))
		assert(round.score == i and round.streak == i and Rules.view(round).answer == topic)
	end
	assert(Rules.pay(p, round, stamp) == "ok")
	local perfect = Q.Count * Q.Coins + Q.Perfect
	assert(p.coins == perfect and p.stats.completed == 0 and p.stats.squad == 0 and #p.awards == 0)
	assert(Rules.pay(p, round, stamp) == "ok" and p.coins == perfect)
	for i = 1, 100 do
		round.id = tostring(i)
		assert(Rules.pay(p, round, stamp) == "ok")
	end
	assert(Rules.today(p, stamp) == Q.Daily and p.coins == Q.Daily)
	assert(Rules.today(p, stamp + 1) == 0)
	local retry = Rules.new("after-midnight", {})
	for i = 1, Q.Count do
		local key = tostring(i)
		Rules.ask(retry, 120 + i, "people", key, 0)
		assert(
			Rules.pick(
				retry,
				key,
				if i == 2 then "숟가락" else Topics[120 + i],
				if i == 1 then retry.current.deadline else 1
			)
		)
		if i == 1 then
			assert(Rules.view(retry).timedOut)
		end
	end
	assert(not retry.history[1] and not retry.history[2] and retry.score == Q.Count - 2)
	assert(Rules.pay(p, retry, stamp + 1) == "ok" and p.coins == Q.Daily + (Q.Count - 2) * Q.Coins)
	assert(Rules.pay(p, round, stamp) ~= "ok")
	assert(Profiles.valid(p))
end
