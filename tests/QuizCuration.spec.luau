--!strict
local Rules = require("../src/server/ProfileRules")
local Catalog = require("../src/server/QuizCatalog")
local Screen = require("../src/server/QuizCuration")
local Q = require("../src/shared/Config").Quiz
local Artist = require("../src/shared/BotArtist")
local Math = require("../src/shared/CanvasMath")
local Codec = require("../src/shared/ArtworkCodec")
local function fixed(): number
	return 0.5
end
return function()
	local left = Artist.quizTile(151, 1, fixed)
	local right = Artist.quizTile(151, 2, fixed)
	local both = Math.compose(2, { left, right })
	local a, b = Rules.make(), Rules.make()
	local profiles = { [100] = a, [200] = b }
	local art = {
		id = "story",
		topicId = 151,
		pixels = Codec.encode(both),
		mode = 2,
		participants = { 100, 200 },
		quizConsent = "a",
	}
	local other = table.clone(art)
	other.quizConsent = "b"
	Rules.save(a, art)
	Rules.save(b, other)
	local row = Catalog.entry(art, profiles, "abc", 1)
	local quality = Screen.screen(art, Codec.decode(art.pixels))
	assert(quality == "ready", quality)
	local white = buffer.create(65536)
	buffer.fill(white, 0, 255)
	assert(Screen.screen(art, Math.compose(2, { white, right })) == "empty")
	buffer.fill(white, 0, 0)
	assert(Screen.screen(art, Math.compose(2, { left, white })) == "empty")
	assert(Screen.grant(a, 100, row) == "unapproved" and a.coins == 0)
	Screen.classify(row, profiles, quality)
	assert(row.automatic and row.status == "approved")
	assert(Screen.grant(a, 100, row) == "ok" and Screen.grant(b, 200, row) == "ok")
	assert(
		a.coins == Q.ArtistCoins
			and b.coins == Q.ArtistCoins
			and not a.quiz
			and Rules.catalog(a)[1].quizBonus == Q.ArtistCoins
	)
	assert(Screen.grant(a, 100, row) == "paid" and Screen.grant(a, 0, row) == "unapproved")
	art.quizConsent = "new"
	assert(Screen.grant(a, 100, row) == "withdrawn")
	local second = Catalog.entry(art, profiles, "abc2", 3)
	Screen.classify(second, profiles, quality)
	assert(Screen.grant(a, 100, second) == "paid" and a.coins == Q.ArtistCoins)
	local list = { row }
	row.status = "flagged"
	assert(Catalog.withdraw(list, row.id) and not list[1].owners)
	assert(Catalog.queue(list, second) and list[1].status == "flagged")
	assert(Catalog.judge(list, row.id, second.ticket, 300, false, 11))
	assert(not Catalog.queue(list, second) and #Catalog.list(list, 300, Rules.make(), 12, function()
		return 1
	end) == 0)
	local solo =
		{ id = "alone", topicId = 151, pixels = art.pixels, mode = 2, participants = { 100, 0 }, quizConsent = "s" }
	Rules.save(a, solo)
	local pending = Catalog.entry(solo, profiles, "solo", 5)
	Screen.classify(pending, profiles, quality)
	assert(pending.status == "pending")
	assert(Catalog.judge({ pending }, solo.id, pending.ticket, 300, true, 20))
	assert(Screen.grant(a, 100, pending) == "ok" and a.coins == 2 * Q.ArtistCoins)
	local nextEntry = Catalog.entry(solo, profiles, "new-id", 21)
	Screen.classify(nextEntry, profiles, quality)
	assert(nextEntry.status == "approved")
	a.quizHoldUntil = 80
	local held = Catalog.entry(solo, profiles, "held", 22)
	Screen.classify(held, profiles, quality)
	assert(held.status == "pending")
	local expired = Catalog.entry(solo, profiles, "old", 32 * 86400)
	Screen.classify(expired, profiles, quality)
	assert(expired.status == "pending")
end
