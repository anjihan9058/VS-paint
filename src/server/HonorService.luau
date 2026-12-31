--!strict
-- Settles recommendations, keeps the two boards and dresses the podium.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Wardrobe = require(Shared.Wardrobe)
local Rules = require(script.Parent.HonorRules)
local Store = require(script.Parent.Storage)
local Profile = require(script.Parent.ProfileService)
local Hall = require(script.Parent.PlazaHall)
local Net = require(script.Parent.Network)
local Honor = {}

type Row = { id: number, value: number, name: string }

local packet: any = { week = {}, all = {}, sample = false }
local ranks: { [number]: any } = {}
local names: { [number]: string } = {}
local onPodium: { [number]: string } = {}
local dirty = false
local changed: (Player) -> () = function(_player: Player) end

local function nameOf(id: number): string
	local player = Players:GetPlayerByUserId(id)
	if player then
		names[id] = player.DisplayName
	end
	if not names[id] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "작가 " .. id % 10000
		end
		names[id] = name
	end
	return names[id]
end

local function list(board: string): { Row }?
	local ok, rows = Store.top(board, Config.BoardSize)
	if not ok then
		return nil
	end
	for _, row in ipairs(rows) do
		row.name = nameOf(row.id)
	end
	return rows
end

-- Winners stand on the podium as themselves, cheering.
local function statue(rank: number, id: number): Model?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromUserIdAsync(id)
	end)
	if not ok or not model then
		return nil
	end
	local place = Hall.podium[rank]
	local root = model:FindFirstChild("HumanoidRootPart")
	local human = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not human then
		model:Destroy()
		return nil
	end
	model.Name = "Winner" .. rank
	model:ScaleTo(place.scale)
	root.Anchored = true
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	model:PivotTo(Hall.stand(rank) * CFrame.new(0, human.HipHeight + root.Size.Y / 2, 0))
	if rank == 1 then
		-- The golden brush takes the place of the avatar's own wings or bag.
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("Accessory") then
				local handle = child:FindFirstChild("Handle")
				if
					child.AccessoryType == Enum.AccessoryType.Back
					or handle and handle:FindFirstChild("BodyBackAttachment")
				then
					child:Destroy()
				end
			end
		end
	end
	local rig = Wardrobe.read(model)
	if rank == 1 and rig then
		-- The winner of the week carries the golden brush, as they do in the plaza.
		Wardrobe.dress(rig, nil, "goldBrush", model)
	end
	task.defer(function()
		local animator = human:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = human
		local clip = Instance.new("Animation")
		clip.AnimationId = ({ "rbxassetid://507770677", "rbxassetid://507770239", "rbxassetid://507766388" })[rank]
		local played, track = pcall(function()
			return animator:LoadAnimation(clip)
		end)
		if played and track then
			track.Looped = true
			track:Play()
		end
	end)
	return model
end

local function podium(rows: { Row }, tag: string)
	for rank = 1, 3 do
		local row = rows[rank]
		local key = if row then row.id .. "/" .. row.value .. tag else ""
		if onPodium[rank] ~= key then
			onPodium[rank] = key
			if row then
				Hall.setPodium(rank, row.name .. tag, row.value, statue(rank, row.id))
			else
				Hall.setPodium(rank, nil, 0, nil)
			end
		end
	end
end

-- Studio starts with empty boards. Clearly marked samples show how a busy week will look.
local function samples(): { Row }
	local rows: { Row } = {}
	for i, player in ipairs(Players:GetPlayers()) do
		if i <= 3 and player.UserId > 0 then
			table.insert(rows, { id = player.UserId, value = 60 - i * 9, name = player.DisplayName })
		end
	end
	local made = {
		"연필왕",
		"크레용",
		"물감통",
		"스케치",
		"지우개",
		"도화지",
		"팔레트",
		"붓끝",
		"낙서왕",
		"색종이",
	}
	for i = #rows + 1, Config.BoardSize do
		table.insert(rows, { id = 0, value = 62 - i * 6, name = made[i] })
	end
	return rows
end

local function refresh()
	local number = Rules.week(os.time())
	local week: any = list("week-" .. number)
	local all: any = list("all")
	local last: any = if week and #week == 0 then list("week-" .. number - 1) else {}
	if not week or not all or not last then
		return
	end
	local sample = Store.isMemory() and #all == 0
	if sample then
		week, all = samples(), samples()
		for _, row in ipairs(all) do
			row.value *= 7
		end
	end
	packet = { week = week, all = all, sample = sample, weekId = number }
	local winners, past = Rules.winners(week, last)
	local before = ranks
	ranks = {}
	if not sample then
		if winners[1] then
			ranks[winners[1].id] = { champion = true }
		end
		for _, row in ipairs(all) do
			local entry = ranks[row.id] or {}
			entry.hall = true
			ranks[row.id] = entry
		end
	end
	local statues = {}
	for _, row in ipairs(winners) do
		if row.id ~= 0 then
			table.insert(statues, row)
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		Net.send(player, "Hall", packet)
		local old, new = before[player.UserId] or {}, ranks[player.UserId] or {}
		if old.champion ~= new.champion or old.hall ~= new.hall then
			task.spawn(changed, player)
		end
	end
	-- Avatar loading may yield. The board should be usable before statues finish loading.
	podium(statues, if sample then " (예시)" elseif past then " (지난주)" else "")
end

-- Rank flags in the same shape as passes, so the shop treats both alike.
function Honor.flags(id: number): { [string]: boolean }
	return ranks[id] or {}
end

function Honor.greet(player: Player)
	Net.send(player, "Hall", packet)
end

-- Called once per finished round. Offline recipients are credited as well.
-- `free` tells whether a player is back in the plaza and can read a message.
function Honor.settle(m: any, free: (Player) -> boolean)
	local now = os.time()
	for _, gift in ipairs(Rules.settle(m)) do
		local gain = 0
		local ok, _, p = Profile.update(gift.id, function(profile)
			local before = profile.stats.likes or 0
			local result = Rules.apply(profile, m.id, gift.voters, gift.win, now)
			gain = profile.stats.likes - before
			return result
		end)
		local player = Players:GetPlayerByUserId(gift.id)
		if ok then
			Store.rank("all", gift.id, p.stats.likes or 0)
			Store.rank("week-" .. Rules.week(now), gift.id, Rules.weekly(p, now))
			dirty = true
		end
		if player and ok then
			changed(player)
			if free(player) then
				local text = if gain > 0
					then "추천 +" .. gain .. "  ·  " .. gain * Config.LikeCoins .. "코인"
					else "오늘 같은 작가에게 받을 수 있는 추천을 모두 받았어요."
				Net.notice(player, if gift.win then "이번 판 최고의 조각이에요! " .. text else text)
			end
		end
	end
end

function Honor.start(onChange: (Player) -> ())
	changed = onChange
	task.spawn(function()
		while true do
			dirty = false
			refresh()
			-- A fresh vote shows up quickly on its own server. Other servers catch up within two minutes.
			local waited = 0
			repeat
				waited += task.wait(5)
			until waited >= 110 or (dirty and waited >= 10) or (packet.sample and waited >= 10)
		end
	end)
end

return Honor
