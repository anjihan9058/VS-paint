--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Store = require(script.Parent.Storage)
local Server = require(script.Parent.ServerConfig)
local Rules = require(script.Parent.ProfileRules)
local Mission = require(script.Parent.MissionRules)
local Profile = require(script.Parent.ProfileService)
local Admin = require(script.Parent.AdminService)
local Economy = require(script.Parent.Economy)
local Commerce = require(script.Parent.MonetizationService)
local Honor = require(script.Parent.HonorService)
local Look = require(script.Parent.LookService)
local Net = require(script.Parent.Network)
local log = require(script.Parent.Analytics)

local Accounts = {}
local passes: { [Player]: any } = {}
local busy: { [Player]: boolean } = {}
local generation: { [Player]: number } = {}
local cheer = "미션 달성! 광장의 미션에서 보상을 받으세요."
local playOpen = RunService:IsStudio()
	or (Server.FreeFormReviewed and Server.UniverseId > 0 and game.GameId == Server.UniverseId)

function Accounts.live(player: Player): any
	return passes[player] or {}
end

function Accounts.refreshRights(player: Player): any
	local version = (generation[player] or 0) + 1
	generation[player] = version
	local owned = Commerce.read(player)
	for flag in pairs(Honor.flags(player.UserId)) do
		owned[flag] = true
	end
	if player.Parent == Players and version == generation[player] then
		passes[player] = owned
	end
	return owned
end

function Accounts.send(player: Player)
	local profile = Profile.get(player.UserId)
	if not profile or player.Parent ~= Players then
		return
	end
	local ids = if Admin.ready() then Commerce.ids else {}
	local shop = Economy.snapshot(profile, Catalog, Admin.settings(), Accounts.live(player), ids)
	Look.wear(player, shop.equipped, Accounts.live(player))
	Net.send(player, "Profile", {
		playOpen = playOpen,
		admin = Admin.allowed(player),
		memory = Store.isMemory(),
		coins = profile.coins,
		stats = profile.stats,
		missions = Mission.view(profile, os.time()),
		works = Rules.catalog(profile),
		blocked = profile.blocked,
		shop = shop,
	})
end

function Accounts.all()
	for _, player in ipairs(Players:GetPlayers()) do
		Accounts.send(player)
	end
end

function Accounts.load(player: Player)
	if busy[player] or player.Parent ~= Players then
		return
	end
	busy[player] = true
	local ok = Profile.load(player.UserId)
	if ok and player.Parent == Players then
		Accounts.refreshRights(player)
		Accounts.send(player)
		Honor.greet(player)
	else
		Net.notice(player, "프로필을 읽지 못했어요. 잠시 후 다시 연결할게요.", "retry")
	end
	busy[player] = nil
end

function Accounts.canPlay(player: Player): boolean
	return playOpen and not Store.closing() and Profile.get(player.UserId) ~= nil
end

function Accounts.attach(player: Player)
	log(player, "lobby_enter")
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 8)
		if player.Parent == Players and Profile.get(player.UserId) then
			Accounts.refreshRights(player)
			Accounts.send(player)
		end
	end)
	task.spawn(Accounts.load, player)
end

function Accounts.remove(player: Player)
	Profile.forget(player.UserId)
	passes[player] = nil
	busy[player] = nil
	generation[player] = nil
end

Commerce.listen(function(player, confirmed, message, pass)
	if confirmed then
		log(player, "purchase", pass)
	end
	local rights = Accounts.refreshRights(player)
	-- Put new things on straight away. That is the moment the buyer wants to be seen.
	if pass and Profile.get(player.UserId) then
		Profile.update(player.UserId, function(p)
			for _, item in ipairs(Catalog.items) do
				if item.pass == pass and item.kind ~= "tools" then
					Economy.equip(p, item, rights, true)
				end
			end
			return "ok"
		end)
	end
	Accounts.send(player)
	Net.notice(player, message)
end)

function Accounts.start()
	Honor.start(function(player)
		Accounts.refreshRights(player)
		Accounts.send(player)
	end)
end

Accounts.adapters = {
	canPlay = Accounts.canPlay,
	compatible = Profile.compatible,
	refresh = Accounts.refreshRights,
	rights = function(player: Player)
		return Economy.rights(Accounts.live(player))
	end,
	profile = function(player: Player)
		if not Profile.get(player.UserId) then
			task.spawn(Accounts.load, player)
		else
			Accounts.send(player)
		end
	end,
	reward = function(player: Player, key: string, mode: number)
		local now, reached = os.time(), false
		local ok, reason = Profile.update(player.UserId, function(p)
			-- The transform can run again after a conflict, so it starts from the profile it is given.
			reached = false
			if not table.find(p.awards, key) then
				local draw, together = Mission.add(p, "draw", now), Mission.add(p, "together", now)
				reached = draw or together
			end
			return Rules.reward(p, key, mode)
		end)
		if ok then
			Accounts.send(player)
			if reached then
				Net.notice(player, cheer)
			end
		else
			Net.notice(player, reason)
		end
	end,
	-- One step of a daily mission outside the round reward, such as a bot round or a recommendation.
	mission = function(player: Player, id: string)
		local now, reached = os.time(), false
		local current = Profile.get(player.UserId)
		if not current or not Mission.open(current, id, now) then
			return
		end
		local ok = Profile.update(player.UserId, function(p)
			reached = Mission.add(p, id, now)
			return "ok"
		end)
		if ok then
			Accounts.send(player)
			if reached then
				Net.notice(player, cheer)
			end
		end
	end,
	honor = Honor.settle,
}

return Accounts
