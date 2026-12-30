--!strict
-- Small daily goals. The server counts them, and both sides read the same list.
export type Mission = { id: string, label: string, hint: string, mark: string, tint: string, goal: number, coins: number }
export type Entry = { count: number, claimed: boolean }

local list: { Mission } = {
	{
		id = "visit",
		label = "광장에 놀러 오기",
		hint = "오늘도 반가워요",
		mark = "home",
		tint = "FFD9A0",
		goal = 1,
		coins = 5,
	},
	{
		id = "draw",
		label = "그림 2장 완성하기",
		hint = "봇이랑 그려도 돼요",
		mark = "pen",
		tint = "FFC2D3",
		goal = 2,
		coins = 15,
	},
	{
		id = "together",
		label = "다른 사람과 1장 완성하기",
		hint = "2인, 4인 모두 좋아요",
		mark = "heart",
		tint = "BFE8D8",
		goal = 1,
		coins = 20,
	},
	{
		id = "praise",
		label = "마음에 든 조각 추천하기",
		hint = "결과 화면의 엄지를 눌러요",
		mark = "thumb",
		tint = "C9DDF7",
		goal = 1,
		coins = 10,
	},
}

local Missions = { list = list, byId = {} :: { [string]: Mission } }
for _, mission in ipairs(list) do
	Missions.byId[mission.id] = table.freeze(mission)
end

function Missions.ready(mission: Mission, entry: Entry?): boolean
	return entry ~= nil and not entry.claimed and entry.count >= mission.goal
end

function Missions.waiting(today: { [string]: Entry }?): number
	local n = 0
	for _, mission in ipairs(list) do
		if today and Missions.ready(mission, today[mission.id]) then
			n += 1
		end
	end
	return n
end

-- The mission worth showing in the plaza: a reward to collect, or else the first open goal.
function Missions.current(today: { [string]: Entry }?): Mission?
	if not today then
		return nil
	end
	local open: Mission? = nil
	for _, mission in ipairs(list) do
		local entry = today[mission.id]
		if Missions.ready(mission, entry) then
			return mission
		elseif not open and entry and not entry.claimed then
			open = mission
		end
	end
	return open
end

return table.freeze(Missions)
