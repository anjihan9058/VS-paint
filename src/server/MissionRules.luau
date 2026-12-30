--!strict
-- Daily missions on a saved profile. Pure functions, so the tests run outside Roblox.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Missions = if shared then require(shared.Missions) else require("../shared/Missions")
local Honor = if script then require(script.Parent.HonorRules) else require("./HonorRules")
local Rules = {}

local function fresh(p: any, now: number): boolean
	return type(p.daily) == "table" and p.daily.day == Honor.day(now)
end

local function open(p: any, now: number): any
	if not fresh(p, now) then
		p.daily = { day = Honor.day(now), counts = {}, claimed = {} }
	end
	return p.daily
end

-- Being here is the visit, so that one needs no saved count.
local function count(daily: any, mission: any): number
	return if mission.id == "visit" then 1 else math.min(mission.goal, daily and daily.counts[mission.id] or 0)
end

-- What the client may see. Reading never changes the profile.
function Rules.view(p: any, now: number): { [string]: { count: number, claimed: boolean } }
	local daily = if fresh(p, now) then p.daily else nil
	local today = {}
	for _, mission in ipairs(Missions.list) do
		today[mission.id] = {
			count = count(daily, mission),
			claimed = daily ~= nil and daily.claimed[mission.id] == true,
		}
	end
	return today
end

-- Whether another step still matters today. It saves a write once the goal is reached.
function Rules.open(p: any, id: string, now: number): boolean
	local mission = Missions.byId[id]
	return mission ~= nil and Rules.view(p, now)[id].count < mission.goal
end

-- Adds one step and tells whether this step reached the goal.
function Rules.add(p: any, id: string, now: number): boolean
	if not Rules.open(p, id, now) then
		return false
	end
	local daily = open(p, now)
	daily.counts[id] = (daily.counts[id] or 0) + 1
	return daily.counts[id] == Missions.byId[id].goal
end

function Rules.claim(p: any, id: string, now: number): string
	local mission = Missions.byId[id]
	if not mission then
		return "없는 미션이에요."
	end
	local entry = Rules.view(p, now)[id]
	if entry.claimed then
		return "오늘은 이미 받은 보상이에요."
	elseif entry.count < mission.goal then
		return "아직 미션을 끝내지 않았어요."
	end
	open(p, now).claimed[id] = true
	p.coins += mission.coins
	return "ok"
end

return table.freeze(Rules)
