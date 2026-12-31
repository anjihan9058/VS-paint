--!strict
local Lang = require("../src/shared/Language")
local Answer = require("../src/server/QuizAnswer")
local Rules = require("../src/server/QuizRules")
return function()
	assert(
		Lang.code("ko-KR") == "ko"
			and Lang.code("en-us") == "en"
			and Lang.code("pt-br") == "pt"
			and Lang.code("it-it") == "it"
			and Lang.code("zh-Hant-TW") == "zt"
			and Lang.code("zh_HK") == "zt"
			and Lang.code("zh-Hans") == "zh"
			and Lang.code("fil-PH") == "tl"
			and Lang.code("tl") == "tl"
			and Lang.code("ar-SA") == "en"
	)
	assert(Answer.matches("ЁЖ", "еж") and Answer.matches("IŞIK", "ışık"))
	assert(Answer.matches("Đường", "duong") and Answer.matches("ŁÓDŹ", "lodz"))
	assert(
		Answer.matches("बिल्ली २", "बिल्ली2")
			and not Answer.matches("बिल्ली २", "बिल्ली")
	)
	assert(Answer.hint("बिल्ली", 0) == "बि_")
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
	assert(Answer.matches("Éléphant", "elephant"))
	assert(Answer.matches("Straße", "STRASSE"))
	assert(Answer.matches("ネコ１２", "ネコ12"))
	assert(not Answer.matches("ネコ", "ネズミ"))
	for _, code in ipairs(require("../src/shared/Language").extra) do
		local player = {}
		Rules.registerLanguage(player, code)
		local titles = Lang.topics(code)
		local seen = {}
		assert(#titles == #en)
		for id, title in ipairs(titles) do
			local key = table.concat(require("../src/shared/QuizText").clean(title), ",")
			assert(key ~= "" and not seen[key], code .. " duplicate " .. id .. " " .. title)
			seen[key] = true
			assert(Answer.valid(title) and Rules.title(player, id) == title, code .. " " .. id)
			for stage = 0, 2 do
				local hint = Answer.hint(title, stage)
				assert(not Answer.matches(title, hint), code .. " leaked " .. id .. " " .. title)
			end
			local round = Rules.new("localized", {})
			Rules.ask(round, id, "people", "id", 0, player)
			assert(Rules.view(round).length == Answer.length(title))
			assert(Rules.pick(round, "id", string.gsub(title, " ", ""), 1, false) and round.current.correct)
		end
		local ui = require("../src/client/Words_" .. code)
		for k in pairs(require("../src/client/Words_en")) do
			assert(ui[k] ~= nil, code .. k)
			local function formats(value: string): string
				local out = {}
				for token in string.gmatch(value, "%%[%.%d]*[sdf]") do
					table.insert(out, token)
				end
				return table.concat(out)
			end
			assert(formats(k) == formats(ui[k]), code .. k)
			for _, cp in utf8.codes(ui[k]) do
				assert(cp < 0xac00 or cp > 0xd7a3, code .. k)
			end
		end
	end
end
