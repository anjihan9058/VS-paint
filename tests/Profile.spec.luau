--!strict
local Rules = require("../src/server/ProfileRules")

return function()
	local p = Rules.make()
	assert(Rules.valid(p) and not Rules.valid({ version = 2 }))
	assert(Rules.first(p))
	p.started = true
	assert(not Rules.first(p) and Rules.valid(p))
	p.started = nil
	Rules.reward(p, "r1", 4)
	Rules.reward(p, "r1", 4)
	assert(p.coins == 10 and p.stats.squad == 1 and p.stats.completed == 1)
	assert(not Rules.first(p), "Players from before the first-round flag are not new")
	for i = 1, 20 do
		assert(Rules.save(p, { id = tostring(i), pixels = "R0" }) == "ok")
	end
	assert(Rules.save(p, { id = "20", pixels = "R0" }) == "ok")
	assert(Rules.save(p, { id = "21", pixels = "R0" }) ~= "ok")
	assert(Rules.catalog(p)[1].pixels == nil and #p.works == 20)
	Rules.delete(p, "6")
	Rules.delete(p, "6")
	assert(#p.works == 19 and not Rules.find(p, "6"))
	assert(Rules.block(p, 10, true) == "ok" and p.blocked["10"])
	assert(Rules.block(p, 10, false) == "ok" and p.blocked["10"] == nil)
end
