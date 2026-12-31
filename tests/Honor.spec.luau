--!strict
local Honor = require("../src/server/HonorRules")
local Economy = require("../src/server/Economy")
local Catalog = require("../src/shared/Catalog")
local Rules = require("../src/server/ProfileRules")

local function round(mode: number, people: { number }): any
	return { id = "r", mode = mode, state = "Reveal", votes = {}, art = { participants = people } }
end

return function()
	-- 2026-12-27 is a Sunday. The Korean week turns at 15:00 UTC.
	local sunday = 1798383600 - 1
	assert(Honor.day(sunday) + 1 == Honor.day(sunday + 1))
	assert(Honor.week(sunday) + 1 == Honor.week(sunday + 1))
	assert(Honor.week(sunday + 1) == Honor.week(sunday + 6 * 86400))

	-- One vote each, never for yourself, an empty seat or a missing region.
	local m = round(4, { 11, 22, 33, 0 })
	assert(not Honor.vote(m, 11, 1) and not Honor.vote(m, 11, 4) and not Honor.vote(m, 11, 5))
	assert(not Honor.vote(m, 11, "2") and not Honor.vote(m, 11, 0 / 0))
	assert(Honor.vote(m, 11, 2) and not Honor.vote(m, 11, 3))
	assert(Honor.count(m)[2] == 1 and Honor.best(Honor.count(m)) == nil)
	assert(Honor.vote(m, 33, 2) and Honor.vote(m, 22, 1))
	assert(Honor.best(Honor.count(m)) == 2)
	assert(Honor.best({ 2, 2, 0, 0 }) == nil and Honor.best({ 1, 0 }) == nil)
	local early = round(2, { 1, 2 })
	early.state = "Drawing"
	assert(not Honor.vote(early, 1, 2))
	local bots = round(2, { 1, 2 })
	bots.bots = true
	assert(not Honor.vote(bots, 1, 2))

	assert(not Honor.vote(round(2, { 1, 2 }), 3, 1))
	local blank = round(2, { 1, 2 })
	blank.eligible = { true, false }
	assert(not Honor.vote(blank, 1, 2))
	blank.flagged = { [1] = true }
	assert(not Honor.vote(blank, 2, 1))
	local gifts = Honor.settle(m)
	assert(#gifts == 2 and gifts[2].id == 22 and gifts[2].win and #gifts[2].voters == 2 and not gifts[1].win)
	m.flagged = { [2] = true }
	assert(#Honor.settle(m) == 1)

	-- Repeats of one round are ignored, and one friend counts three times a day at most.
	local p = Rules.make()
	Honor.apply(p, "a", { 5, 6 }, true, sunday)
	Honor.apply(p, "a", { 5, 6 }, true, sunday)
	assert(p.stats.likes == 2 and p.stats.wins == 1 and p.coins == 6 and Rules.valid(p))
	for i = 1, 5 do
		Honor.apply(p, "b" .. i, { 5 }, false, sunday)
	end
	assert(p.stats.likes == 4 and Honor.weekly(p, sunday) == 4)
	Honor.apply(p, "c", { 5 }, false, sunday + 1)
	assert(p.stats.likes == 5 and Honor.weekly(p, sunday + 1) == 1 and Honor.weekly(p, sunday) == 0)

	-- An empty Monday keeps last week's winners on the podium. The first new vote replaces them.
	local fresh, past = { { id = 1, value = 1 } }, { { id = 2, value = 40 } }
	local shown, old = Honor.winners({}, past)
	assert(shown == past and old)
	shown, old = Honor.winners(fresh, past)
	assert(shown == fresh and not old)
	shown, old = Honor.winners({}, {})
	assert(#shown == 0 and not old)

	-- Earned titles follow the counters and the board. No coins or passes can buy them.
	local items = Catalog.byId
	assert(Economy.owns(p, items.liked1, {}) and not Economy.owns(p, items.liked30, {}))
	assert(not Economy.owns(Rules.make(), items.win1, {}) and Economy.owns(p, items.win1, {}))
	assert(Economy.owns(p, items.champion, { champion = true }) and not Economy.owns(p, items.champion, {}))
	assert(Economy.owns(p, items.master, { hall = true }) and not Economy.owns(p, items.master, { champion = true }))
	p.coins = 99999
	local open = { prices = {}, listed = {} }
	for _, item in ipairs(Catalog.items) do
		local ways = (if item.cost then 1 else 0)
			+ (if item.pass then 1 else 0)
			+ (if item.bundle then 1 else 0)
			+ (if item.stat then 1 else 0)
			+ (if item.rank then 1 else 0)
			+ (if item.staff then 1 else 0)
		assert(ways == 1 or (ways == 0 and item.hidden), item.id)
		assert(Catalog.names[item.kind] and table.find(Catalog.kinds, item.kind), item.id)
		if item.bundle then
			assert(items[item.bundle].cost, item.id)
		end
		if item.stat or item.rank or item.bundle or item.staff then
			assert(Economy.buy(p, item, {}, open, 0) ~= "ok", item.id)
		end
	end

	-- An aura is a separate slot and board-only gear disappears when rank is lost.
	local fan = Rules.make()
	assert(Catalog.worn.aura == "Aura")
	assert(Economy.equip(fan, items.pencilAura, {}, true) == "ok")
	assert(Economy.equip(fan, items.galaxy, {}, true) ~= "ok")
	fan.stats.completed = 12
	for _, id in ipairs({ "galaxy", "galaxyWings", "swirlAura", "eraserThief" }) do
		assert(Economy.equip(fan, items[id], {}, true) == "ok", id)
	end
	local dressed = Economy.snapshot(fan, Catalog, open, {}, {}).equipped
	assert(dressed.aura == "swirlAura" and dressed.gear == "galaxyWings" and dressed.outfit == "galaxy")
	assert(dressed.title == "eraserThief")
	assert(Economy.equip(fan, items.haloAura, {}, true) ~= "ok")
	assert(Economy.equip(fan, items.legendTitle, { hall = true }, true) ~= "ok")
	assert(Economy.equip(fan, items.haloAura, { hall = true }, true) == "ok")
	assert(Economy.equip(fan, items.legendTitle, { champion = true }, true) == "ok")
	local lost = Economy.snapshot(fan, Catalog, open, {}, {}).equipped
	assert(not lost.aura and not lost.title and lost.outfit == "galaxy")

	-- The showcase always offers a costume, back gear and something cheap, and all of it can be tried on.
	for day = 0, 30 do
		local kinds = {}
		for _, id in ipairs(Catalog.featured(day)) do
			local item = items[id]
			kinds[item.kind] = true
			assert(item.cost, id)
		end
		assert(kinds.outfit and kinds.gear)
	end
end
