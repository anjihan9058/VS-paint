--!strict
local Quiz = require("../src/server/QuizCatalog")
local Profiles = require("../src/server/ProfileRules")
local function art(id: string, team: { number }, topic: number): any
	return { id = id, participants = team, topicId = topic, mode = #team, pixels = "private", created = 1 }
end
return function()
	local a, b, me = Profiles.make(), Profiles.make(), Profiles.make()
	local all = { [1] = a, [2] = b, [3] = me }
	local left, right = art("team", { 1, 2 }, 3), art("team", { 1, 2 }, 3)
	local mix = art("pair", { 1, 0 }, 4)
	Profiles.save(a, left)
	Profiles.save(a, mix)
	Profiles.save(b, right)
	assert(not Quiz.entry(left, all, "ticket", 10))
	left.quizConsent = "a"
	assert(not Quiz.entry(left, all, "ticket", 10))
	right.quizConsent = "b"
	mix.quizConsent = "c"
	local row = Quiz.entry(left, all, "ticket", 10)
	assert(row.full and not row.pixels)
	local mixed = Quiz.entry(mix, all, "second", 10)
	assert(mixed and not mixed.full)
	local rows = {}
	assert(Quiz.queue(rows, mixed) and Quiz.queue(rows, row))
	assert(Quiz.queue(rows, row) and #rows == 2)
	local function roll(n: number): number
		return n
	end
	assert(#Quiz.list(rows, 3, me, 11, roll) == 0)
	assert(not Quiz.judge(rows, "team", "ticket", 1, true))
	assert(not Quiz.judge(rows, "team", "fake", 3, true))
	assert(Quiz.judge(rows, "team", "ticket", 4, true))
	assert(Quiz.judge(rows, "pair", "second", 4, true))
	local selected = Quiz.list(rows, 3, me, 11, roll)
	assert(#selected == 2 and selected[1].id == "team" and selected[2].id == "pair")
	local fresh = table.clone(row)
	fresh.id = "fresh"
	fresh.topic = 5
	local ordered = Quiz.list({ mixed, row, fresh }, 3, me, 11, roll, { row.topic })
	assert(ordered[1] == fresh and ordered[2] == row and ordered[3] == mixed)
	assert(#Quiz.list(rows, 1, a, 11, roll) == 0)
	assert(Quiz.resolve(row, 3, me, all, 11).id == row.id)
	a.blocked["3"] = true
	assert(not Quiz.resolve(row, 3, me, all, 11))
	a.blocked["3"] = nil
	me.blocked["1"] = true
	assert(#Quiz.list(rows, 3, me, 11, roll) == 0)
	me.blocked["1"] = nil
	right.quizConsent = nil
	assert(not Quiz.resolve(row, 3, me, all, 11))
	right.quizConsent = "fresh"
	assert(not Quiz.resolve(row, 3, me, all, 11))
	local second = Quiz.entry(left, all, "new", 20)
	assert(Quiz.queue(rows, second) and #rows == 2)
	assert(not Quiz.judge(rows, "team", "ticket", 4, true))
	assert(#Quiz.list(rows, 3, me, 21, roll) == 1)
	assert(Quiz.judge(rows, "team", "new", 4, true))
	Profiles.delete(b, "team")
	assert(not Quiz.resolve(second, 3, me, all, 21))
	assert(not Quiz.entry(left, all, "third", 21))
	mixed.status = "flagged"
	assert(not Quiz.list(rows, 3, me, 21, roll)[2])
	assert(Quiz.judge(rows, "pair", "second", 4, false))
	Quiz.compact(rows, 31 * 86400)
	assert(#rows == 0)
end
