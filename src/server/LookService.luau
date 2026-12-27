--!strict
-- Publishes what each player wears as attributes. Every client builds the parts for itself,
-- so costumes cost the server nothing and characters stay untouched.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(script.Parent.Network)
local Look = {}

local worn: { [Player]: any } = {}
local trials: { [Player]: { id: string, kind: string } } = {}
local tried: { [Player]: { [string]: number } } = {}

local function publish(player: Player)
	local equipped = worn[player] or {}
	local trial = trials[player]
	for kind, attribute in pairs(Catalog.worn :: { [string]: string }) do
		local id: string? = equipped[kind]
		if trial and trial.kind == kind then
			id = trial.id
		end
		if player:GetAttribute(attribute) ~= id then
			player:SetAttribute(attribute, id)
		end
	end
end

local function finish(player: Player)
	local trial = trials[player]
	if trial then
		trials[player] = nil
		publish(player)
		Net.send(player, "Trial", trial.id, 0)
	end
end

function Look.wear(player: Player, equipped: { [string]: string }, rights: any)
	local before = worn[player] or {}
	local trial = trials[player]
	worn[player] = equipped
	-- Choosing something real for the same spot ends the trial.
	if trial and before[trial.kind] ~= equipped[trial.kind] then
		finish(player)
	end
	publish(player)
	player:SetAttribute("Rank", if rights.champion then "champion" elseif rights.hall then "hall" else nil)
end

-- Lends an item for a few seconds in the plaza. Earned items cannot be borrowed.
function Look.try(player: Player, item: any): string
	if not (Catalog.worn :: any)[item.kind] or not (item.cost or item.pass) then
		return "이 아이템은 직접 얻어야 입어볼 수 있어요."
	end
	local now = os.clock()
	local last = tried[player] or {}
	tried[player] = last
	local wait = Config.TryAgain - (now - (last[item.id] or -Config.TryAgain))
	if wait > 0 then
		return string.format("%d분 뒤에 다시 입어볼 수 있어요.", math.ceil(wait / 60))
	end
	last[item.id] = now
	local trial = { id = item.id, kind = item.kind }
	trials[player] = trial
	publish(player)
	Net.send(player, "Trial", item.id, workspace:GetServerTimeNow() + Config.TrySeconds)
	task.delay(Config.TrySeconds, function()
		if trials[player] == trial then
			finish(player)
		end
	end)
	return "ok"
end

Players.PlayerRemoving:Connect(function(player)
	worn[player] = nil
	trials[player] = nil
	tried[player] = nil
end)

return Look
