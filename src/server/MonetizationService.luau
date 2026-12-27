--!strict
local Market = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = require(script.Parent.ServerConfig)
local Economy = require(script.Parent.Economy)
local Commerce = {}

local ids: { [string]: number } = {}
local inverse: { [number]: string } = {}
local prompts: { [number]: { id: number, sent: number } } = {}
local linked = Server.UniverseId > 0 and game.GameId == Server.UniverseId

if linked then
	for name, id in pairs(Server.PassIds) do
		if type(id) ~= "number" or id < 0 or id % 1 ~= 0 or id > 9007199254740991 or inverse[id] then
			warn("[HalfDraw] Invalid or duplicate Pass ID. Commerce has been disabled.")
			table.clear(ids)
			table.clear(inverse)
			break
		elseif id > 0 then
			ids[name] = id
			inverse[id] = name
		end
	end
end
Commerce.linked = table.freeze(ids)
Commerce.ids = if Server.LiveCommerce then Commerce.linked else table.freeze({})

function Commerce.check(player: Player, key: string): boolean
	local id = ids[key]
	if not id then
		return false
	end
	local ok, has = pcall(function()
		return Market:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and has == true
end

-- Do not grant permanent rights from prompts, saved flags or a client's purchase report.
function Commerce.read(player: Player): any
	local result: { [string]: boolean } = {}
	for key in pairs(ids) do
		result[key] = Commerce.check(player, key)
	end
	return result
end

function Commerce.prompt(player: Player, item: any, settings: any, p: any): string
	local shown = Economy.listing(item, settings)
	local passId = item.pass and Commerce.ids[item.pass]
	if not shown or not passId then
		return "현재 판매 중인 패스가 아니에요."
	end
	local last = prompts[player.UserId]
	if last and os.clock() - last.sent < 30 then
		return "기존 결제 창을 먼저 닫아 주세요."
	end
	prompts[player.UserId] = { id = passId, sent = os.clock() }
	local owns = Economy.owns(p, item, Commerce.read(player))
	local ok, result = pcall(function()
		local info = Market:GetProductInfoAsync(passId, Enum.InfoType.GamePass)
		if owns or not info.IsForSale or type(info.PriceInRobux) ~= "number" or player.Parent ~= Players then
			return false
		end
		Market:PromptGamePassPurchase(player, passId)
		return true
	end)
	if not ok or not result then
		prompts[player.UserId] = nil
		return if owns
			then "이미 사용할 수 있는 아이템이에요."
			else "패스 판매 상태를 확인해 주세요."
	end
	return "ok"
end

-- The last argument names the pass that can now be used.
function Commerce.listen(refresh: (Player, boolean, string, string?) -> ())
	Market.PromptGamePassPurchaseFinished:Connect(function(who, passId, succeeded)
		if not who:IsA("Player") or not inverse[passId] or who.Parent ~= Players then
			return
		end
		local pending = prompts[who.UserId]
		if pending and pending.id == passId then
			prompts[who.UserId] = nil
		end
		if not succeeded then
			refresh(who, false, "구매를 취소했어요.")
			return
		end
		local access = false
		for i = 1, 3 do
			access = Commerce.check(who, inverse[passId])
			if access then
				break
			end
			task.wait(i)
		end
		-- A free trial grants access too. Count only confirmed ownership as a purchase.
		local ok, ownership = pcall(function()
			return (Market :: any):GetPassOwnershipAsync(who, passId)
		end)
		local known = ok and ownership ~= nil
		local owned = known and ownership.Owned == true
		local message = "소유권 확인이 늦어지고 있어요. 상점을 다시 열어 주세요."
		if access and owned then
			message = "구매를 확인했어요. 고마워요!"
		elseif access and known then
			message = "무료 체험을 시작했어요. 이번 접속 동안 마음껏 써 보세요."
		elseif access then
			message = "사용 권한을 확인했어요."
		end
		refresh(who, access and owned and not RunService:IsStudio(), message, if access then inverse[passId] else nil)
	end)
	Players.PlayerRemoving:Connect(function(player)
		prompts[player.UserId] = nil
	end)
end

return Commerce
