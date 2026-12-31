--!strict
local Answers = require("../src/server/QuizAnswer")
local Topics = require("../src/shared/Topics")
local Rules = require("../src/server/QuizRules")

return function()
	for _, title in ipairs(Topics) do
		assert(Answers.matches(title, title))
		local compact = string.gsub(title, " ", "")
		assert(Answers.matches(title, "  " .. compact .. "　!"))
		assert(not Answers.matches(title, compact .. "추가"))
		for i = 0, 2 do
			assert(Answers.hint(title, i) ~= title)
		end
	end
	assert(not Answers.matches("고양이", "고양"))
	assert(not Answers.matches("고양이", "고양미"))
	assert(not Answers.matches(Topics[151], "해골 노래방 카페인"))
	assert(not Answers.matches(Topics[151], "새벽에 해골이 노래방에서 노래를 부른다"))
	assert(Answers.matches("가나다라마바사아자차", "가나다라마바사아자카"))
	assert(not Answers.matches("가나다라마바사아자차", "가나다라하바사아자카"))
	assert(Answers.matches(Topics[151], "새벅에카페인중독에걸린해골이노래방에서노레를부른다"))
	assert(
		not Answers.matches(Topics[151], "새벅에카페인중독에걸린해골이노레방에서노레를부른다")
	)
	assert(not Answers.matches(Topics[151], Answers.hint(Topics[151], 2)))
	local r = Rules.new("skip", {})
	Rules.ask(r, 151, "people", "s", 0)
	assert(Rules.pick(r, "s", "", 2, true))
	assert(r.current.skipped and not r.current.correct and r.score == 0)
end
