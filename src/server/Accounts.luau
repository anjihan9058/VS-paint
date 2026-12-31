--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Flags = require(Shared.Flags)
local Store = require(script.Parent.Storage)
local Server = require(script.Parent.ServerConfig)
local Rules = require(script.Parent.ProfileRules)
local QuizRules = require(script.Parent.QuizRules)
local QuizPool = require(script.Parent.QuizPool)
local Profile = require(script.Parent.ProfileService)
local Admin = require(script.Parent.AdminService)
local Economy = require(script.Parent.Economy)
local Commerce = require(script.Parent.MonetizationService)
local Honor = require(script.Parent.HonorService)
local HonorRules = require(script.Parent.HonorRules)
local Look = require(script.Parent.LookService)
local Net = require(script.Parent.Network)
local log = require(script.Parent.Analytics)

local Accounts = {}
local passes: { [Player]: any } = {}
local busy: { [Player]: boolean } = {}
local generation: { [Player]: number } = {}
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
	owned.staff = Admin.allowed(player) or nil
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
	shop.packs = if Admin.ready() then Commerce.packs else {}
	Look.wear(player, shop.equipped, Accounts.live(player))
	local flag = if Flags.name(profile.flag) then profile.flag else nil
	player:SetAttribute("Flag", flag)
	Net.send(player, "Profile", {
		playOpen = playOpen,
		admin = Admin.allowed(player),
		memory = Store.isMemory(),
		first = Rules.first(profile),
		coins = profile.coins,
		quizToday = QuizRules.today(profile, QuizRules.day(os.time())),
		stats = profile.stats,
		weekly = HonorRules.weekly(profile, os.time()),
		weekId = HonorRules.week(os.time()),
		works = Rules.catalog(profile),
		blocked = profile.blocked,
		flag = flag,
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
		task.defer(function()
			if QuizPool.collect(player.UserId) > 0 and player.Parent == Players then
				Accounts.send(player)
				Net.notice(player, "받지 못한 퀴즈 채택 코인을 지갑에 넣었어요.")
			end
		end)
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

Commerce.receipts(function(receipt, pack)
	local ok, fresh = Profile.credit(receipt.PlayerId, receipt.PurchaseId, pack.coins, receipt.CurrencySpent)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player and ok and fresh then
		log(player, "coin_pack", pack.key)
		Accounts.send(player)
		Net.notice(player, "코인을 받았어요. 고마워요!")
	elseif player and not ok then
		Net.notice(player, "코인 저장이 늦어지고 있어요. 다시 들어오면 받을 수 있어요.")
	end
	return ok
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
	first = function(player: Player): boolean
		local profile = Profile.get(player.UserId)
		return profile ~= nil and Rules.first(profile)
	end,
	began = function(player: Player)
		local profile = Profile.get(player.UserId)
		if profile and Rules.first(profile) then
			Profile.update(player.UserId, function(p)
				p.started = true
				return "ok"
			end)
		end
	end,
	reward = function(player: Player, key: string, mode: number, achieved: boolean)
		local ok, reason = Profile.update(player.UserId, function(p)
			return Rules.reward(p, key, mode, achieved)
		end)
		if ok then
			Accounts.send(player)
		else
			Net.notice(player, reason)
		end
	end,
	honor = Honor.settle,
}

return Accounts
