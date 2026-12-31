--!strict
local Lang = require("../src/shared/Language")
local Answer = require("../src/server/QuizAnswer")
local Rules = require("../src/server/QuizRules")
return function()
	assert(Lang.code("ko-KR") == "ko" and Lang.code("en-us") == "en" and Lang.code("pt-br") == "en")
	local user = {}
	Rules.registerLanguage(user, "en")
	Rules.registerLanguage(user, "ko")
	local names = {}
	local en = Lang.topics("en")
	assert(#en == #Lang.topics("ko") and en[123] == "Spoon and fork dancing")
	for id, title in ipairs(en) do
		local key = string.lower(string.gsub(title, " ", ""))
		assert(not names[key] and #title <= 64 and not title:find("[^%w %%]"), title)
		names[key] = true
		local round = Rules.new("test", {})
		Rules.ask(round, id, "people", "key", 0, user)
		local packet = Rules.view(round)
		assert(packet.length == Answer.length(title) and packet.hint == Answer.hint(title, 0))
		assert(packet.answer == nil and packet.title == nil)
		for stage = 0, 2 do
			assert(not Answer.matches(title, Answer.hint(title, stage)))
		end
		assert(Rules.pick(round, "key", key, 1, false) and round.current.correct)
	end
	assert(not Answer.matches(en[151], "skeleton karaoke"))
end
