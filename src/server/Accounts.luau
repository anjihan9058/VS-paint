--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Store = require(script.Parent.Storage)
local Server = require(script.Parent.ServerConfig)
local Rules = require(script.Parent.ProfileRules)
local Profile = require(script.Parent.ProfileService)
local Admin = require(script.Parent.AdminService)
local Economy = require(script.Parent.Economy)
local Commerce = require(script.Parent.MonetizationService)
local Net = require(script.Parent.Network)
local log = require(script.Parent.Analytics)

local Accounts = {}
local passes: { [Player]: any } = {}
local busy: { [Player]: boolean } = {}
local generation: { [Player]: number } = {}
local playOpen = RunService:IsStudio()
	or (Server.FreeFormReviewed and Server.UniverseId > 0 and game.GameId == Server.UniverseId)

local function nameplate(player: Player, equipped: any)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("ArtistName")
	if old then
		old:Destroy()
	end
	local title = Catalog.byId[equipped.title]
	local badge = Catalog.byId[equipped.plaza]
	if not title and not badge then
		return
	end
	local plate = Instance.new("BillboardGui")
	plate.Name = "ArtistName"
	plate.Size = UDim2.fromOffset(150, 28)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 2.9, 0)
	plate.MaxDistance = 45
	plate.Parent = head
	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.fromScale(1, 1)
	tag.BackgroundColor3 = Color3.fromHex(if badge then badge.tint else "FFF9E9")
	tag.TextColor3 = Color3.fromHex("25233D")
	tag.TextSize = 15
	tag.Font = Enum.Font.GothamBold
	tag.Text = if title then title.label else player.DisplayName
	tag.Parent = plate
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = tag
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = tag.TextColor3
	stroke.Thickness = 2
	stroke.Parent = tag
end

function Accounts.live(player: Player): any
	return passes[player] or {}
end

function Accounts.refreshRights(player: Player): any
	local version = (generation[player] or 0) + 1
	generation[player] = version
	local owned = Commerce.read(player)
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
	nameplate(player, shop.equipped)
	Net.send(player, "Profile", {
		playOpen = playOpen,
		admin = Admin.allowed(player),
		memory = Store.isMemory(),
		coins = profile.coins,
		stats = profile.stats,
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

Commerce.listen(function(player, confirmed, message)
	if confirmed then
		log(player, "purchase")
	end
	Accounts.refreshRights(player)
	Accounts.send(player)
	Net.notice(player, message)
end)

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
		local ok, reason = Profile.update(player.UserId, function(p)
			return Rules.reward(p, key, mode)
		end)
		if ok then
			Accounts.send(player)
		else
			Net.notice(player, reason)
		end
	end,
}

return Accounts
