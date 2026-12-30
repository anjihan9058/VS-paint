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
	assert(Economy.owns(p, items.fine, artist) and Economy.owns(p, items.artTitle, artist))
	assert(not Economy.owns(p, items.artTitle, {}))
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
	assert(Economy.snapshot(p, Catalog, shop, { titleComet = true }, {}).equipped.title == "comet")
end
