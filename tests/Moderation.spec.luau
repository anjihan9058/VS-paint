--!strict
local Rules = require("../src/server/ModerationRules")

return function()
	local art = { id = "picture", participants = { 5, 8, 0, 6 } }
	assert(not Rules.prepare(art, 9, 1, 1, 8))
	assert(not Rules.prepare(art, 5, 1, 1, 8))
	assert(not Rules.prepare(art, 5, 3, 1, 8))
	assert(not Rules.prepare(art, 5, 2, 0, 8))
	assert(not Rules.prepare(art, 5, 2, 4.5, 8))
	local record = assert(Rules.prepare(art, 5, 2, 1, 8))
	local incident = Rules.merge(nil, art, record)
	assert(record.target == 8 and record.slot == 2 and record.actor == 5)
	assert(#Rules.merge(incident, art, record).reports == 1)
	assert(#Rules.merge(incident, art, Rules.prepare(art, 5, 4, 2, 12)).reports == 2)
end
