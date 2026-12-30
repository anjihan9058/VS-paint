--!strict
local Missions = require("../src/shared/Missions")
local Mission = require("../src/server/MissionRules")
local Rules = require("../src/server/ProfileRules")

return function()
	-- Midnight in Korea is 15:00 UTC.
	local day = 1798642800
	assert((day + 32400) % 86400 == 0)
	local p = Rules.make()
	local before = Mission.view(p, day)
	assert(p.daily == nil and before.visit.count == 1 and before.draw.count == 0)
	assert(Missions.waiting(before) == 1 and (Missions.current(before) :: any).id == "visit")

	assert(Mission.claim(p, "visit", day) == "ok" and p.coins == 5)
	assert(Mission.claim(p, "visit", day) ~= "ok" and p.coins == 5)
	assert(Mission.claim(p, "nothing", day) ~= "ok" and Mission.claim(p, "draw", day) ~= "ok" and p.coins == 5)
	assert((Missions.current(Mission.view(p, day)) :: any).id == "draw")

	assert(not Mission.add(p, "draw", day) and Mission.add(p, "draw", day))
	assert(not Mission.open(p, "draw", day) and not Mission.add(p, "draw", day))
	assert(Mission.view(p, day).draw.count == 2 and not Mission.add(p, "nothing", day))
	assert((Missions.current(Mission.view(p, day)) :: any).id == "draw")
	assert(Mission.claim(p, "draw", day + 86399) == "ok" and p.coins == 20)
	assert(Rules.valid(p))

	-- The next day starts over, and an unclaimed reward does not carry on.
	Mission.add(p, "praise", day)
	local tomorrow = Mission.view(p, day + 86400)
	assert(tomorrow.praise.count == 0 and not tomorrow.visit.claimed and Missions.waiting(tomorrow) == 1)
	assert(Mission.claim(p, "praise", day + 86400) ~= "ok")
	assert(Mission.claim(p, "visit", day + 86400) == "ok" and p.coins == 25)

	-- Everything collected leaves nothing to show.
	for _, mission in ipairs(Missions.list) do
		for _ = 1, mission.goal do
			Mission.add(p, mission.id, day + 86400)
		end
		Mission.claim(p, mission.id, day + 86400)
	end
	local done = Mission.view(p, day + 86400)
	assert(Missions.current(done) == nil and Missions.waiting(done) == 0 and p.coins == 70)
end
