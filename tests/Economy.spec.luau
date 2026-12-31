--!strict
local Catalog = require("../src/shared/Catalog")
local Economy = require("../src/server/Economy")
local Rules = require("../src/server/ProfileRules")

return function()
	local p = Rules.make()
	local artist = { artist = true }
	local items = Catalog.byId
	local shop = { prices = { lemon = 20 }, listed = { mint = false } }
	assert(not table.find(Catalog.kinds, "tools"))
	for _, item in ipairs(Catalog.items) do
		assert(item.kind ~= "tools")
	end
	for _, id in ipairs({ "fine", "paint", "artist" }) do
		assert(not Economy.listing(items[id], { listed = { [id] = true }, prices = {} }))
	end
	assert(Economy.rights(artist).paint and Economy.rights(artist).fine)
	assert(Economy.owns(p, items.fine, artist) and not Economy.owns(p, items.artTitle, artist))
	assert(Economy.grant(p, items.fine, true) ~= "ok")
	assert(Economy.equip(p, items.lemon, {}, true) ~= "ok")
	p.coins = 100
	assert(Economy.buy(p, items.lemon, {}, shop, 1) ~= "ok")
	assert(Economy.buy(p, items.mint, {}, shop, 60) ~= "ok")
	assert(Economy.buy(p, items.lemon, {}, shop, 20) == "ok")
	assert(Economy.buy(p, items.lemon, {}, shop, 20) == "ok" and p.coins == 80)
	Economy.grant(p, items.lemon, true)
	Economy.grant(p, items.lemon, false)
	assert(Economy.owns(p, items.lemon, {}))
	assert(Economy.grant(p, items.comet, true) == "ok" and Economy.owns(p, items.comet, {}))
	assert(Economy.equip(p, items.comet, {}, true) == "ok")
	Economy.grant(p, items.comet, false)
	assert(not Economy.owns(p, items.comet, {}))
	assert(Economy.snapshot(p, Catalog, shop, {}, {}).equipped.title == nil)

	-- Everything in the shop is bought with coins. No item asks for Robux directly.
	for _, item in ipairs(Catalog.items) do
		assert(not item.pass, item.id)
	end
	-- A costume brings its title along.
	local cat = Rules.make()
	cat.coins = items.halfcat.cost
	assert(not Economy.owns(cat, items.catTitle, {}))
	assert(Economy.equip(cat, items.catTitle, {}, true) ~= "ok")
	assert(Economy.buy(cat, items.halfcat, {}, { prices = {}, listed = {} }, items.halfcat.cost) == "ok")
	assert(cat.coins == 0 and Economy.owns(cat, items.catTitle, {}))
	assert(Economy.equip(cat, items.catTitle, {}, true) == "ok")

	-- Items that used to be earned stay with the people who had earned them, and only with them.
	local veteran, rookie = Rules.make(), Rules.make()
	veteran.priced, rookie.priced = nil, nil
	veteran.stats.challenges, veteran.stats.likes, rookie.stats.challenges = 8, 25, 2
	veteran.equipped.outfit = "dragon"
	Rules.upgrade(veteran)
	Rules.upgrade(rookie)
	rookie.stats.challenges = 99
	Rules.upgrade(rookie)
	assert(Economy.owns(veteran, items.dragon, {}) and Economy.owns(veteran, items.dragonWings, {}))
	assert(Economy.owns(veteran, items.crystalWings, {}) and not Economy.owns(veteran, items.brushTail, {}))
	assert(Economy.snapshot(veteran, Catalog, shop, {}, {}).equipped.outfit == "dragon")
	assert(not Economy.owns(rookie, items.dragon, {}) and Rules.valid(veteran))

	-- A receipt that arrives again adds nothing.
	local buyer = Rules.make()
	assert(Rules.credit(buyer, "a", 500, 49, 1) and not Rules.credit(buyer, "a", 500, 49, 2))
	assert(Rules.credit(buyer, "b", 500, 49, 3) and buyer.coins == 1000 and #buyer.receipts == 2)
	assert(Rules.valid(buyer))

	-- Operators' things: nobody else can see, buy, be granted or keep them, whatever the shop settings say.
	local staff = 0
	for _, item in ipairs(Catalog.items) do
		if item.staff then
			staff += 1
			local id = item.id
			local fan = Rules.make()
			fan.coins = 99999
			fan.stats.completed, fan.stats.likes = 9999, 9999
			local forced = { prices = { [id] = 1 }, listed = { [id] = true } }
			local everything = { champion = true, hall = true, artist = true, fine = true, paint = true }
			assert(not Economy.listing(item, forced), id)
			assert(Economy.buy(fan, item, everything, forced, 1) ~= "ok" and fan.coins == 99999, id)
			assert(Economy.grant(fan, item, true) ~= "ok" and not fan.grants[id], id)
			-- Even a profile that was tampered with shows nothing.
			fan.grants[id], fan.unlockedCosmetics[id], fan.equipped[item.kind] = true, true, id
			assert(not Economy.owns(fan, item, everything), id)
			assert(Economy.equip(fan, item, everything, true) ~= "ok", id)
			local seen = Economy.snapshot(fan, Catalog, forced, everything, {})
			assert(seen.equipped[item.kind] == nil, id)
			for _, row in ipairs(seen.items) do
				assert(row.id ~= id)
			end
			-- An operator wears it without any purchase, and loses it with the role.
			assert(Economy.equip(fan, item, { staff = true }, true) == "ok", id)
			assert(Economy.snapshot(fan, Catalog, forced, { staff = true }, {}).equipped[item.kind] == id)
		end
	end
	assert(staff == 2)
end
