--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Validate = require(Shared.StrokeValidation)
local Access = require(script.Parent.AdminAccess)
local Store = require(script.Parent.Storage)
local Rules = require(script.Parent.ProfileRules)
local Profile = require(script.Parent.ProfileService)
local Economy = require(script.Parent.Economy)
local Admin = {}

local settings: any = { listed = {}, prices = {}, audit = {}, revision = 0 }
local key = "shop/v1"
local loaded = false

Admin.allowed = Access.allowed

function Admin.settings(): any
	return settings
end

function Admin.refresh(): boolean
	local ok, current = Store.read(key)
	if ok and (current == nil or type(current.revision) == "number") then
		loaded = true
		if current and current.revision > settings.revision then
			settings = current
			return true
		end
	elseif not loaded then
		warn("[HalfDraw] Shop controls unavailable")
	end
	return false
end

function Admin.ready(): boolean
	return loaded
end

function Admin.configure(player: Player, action: string, id: string, value: any, revision: number): (boolean, string)
	if not Admin.allowed(player) or not loaded then
		return false, "권한 또는 상점 설정을 확인해 주세요."
	end
	local item = Catalog.byId[id]
	if not item or item.kind == "tools" then
		return false, "등록되지 않은 아이템이에요."
	elseif item.staff then
		return false, "운영자 전용 아이템은 진열하지 않아요."
	end
	if action == "price" then
		if not item.cost or not Validate.integer(value, 1, 99999) then
			return false, "코인 가격은 1~99,999 사이의 정수예요."
		end
	elseif action ~= "list" or type(value) ~= "boolean" then
		return false, "올바르지 않은 설정이에요."
	end
	local event = { actor = player.UserId, at = os.time(), action = action, item = id, value = value }
	local ok, result = Store.update(key, function(old)
		local data = old or { listed = {}, prices = {}, audit = {}, revision = 0 }
		if data.revision ~= revision then
			local last = data.audit[#data.audit]
			if
				last
				and last.actor == event.actor
				and last.at == event.at
				and last.item == id
				and last.action == action
				and last.value == value
			then
				return data
			end
			return nil
		end
		if action == "price" then
			data.prices[id] = value
		else
			data.listed[id] = value
		end
		data.revision += 1
		Rules.record(data.audit, event, 100)
		return data
	end)
	if not ok or not result then
		Admin.refresh()
		return false, "설정을 다시 불러왔어요. 변경 사항을 확인해 주세요."
	end
	if result.revision >= settings.revision then
		settings = result
	end
	return true, "상점 설정을 저장했어요."
end

-- Turns a username into an account number, so nobody has to look the number up.
function Admin.find(text: string): (number?, string)
	local name = string.match(text, "^@?([%w_]+)$")
	if not name or #name < 3 or #name > 20 then
		return nil, "Roblox 이름은 영문, 숫자, 밑줄로 3~20자예요."
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if string.lower(player.Name) == string.lower(name) then
			return player.UserId, ""
		end
	end
	local ok, id = pcall(function()
		return Players:GetUserIdFromNameAsync(name)
	end)
	if not ok or type(id) ~= "number" then
		return nil, "@" .. name .. " 사용자를 찾지 못했어요."
	end
	return id, ""
end

function Admin.grant(player: Player, target: number, id: string, on: boolean): (boolean, string)
	local item = Catalog.byId[id]
	local minimum = if RunService:IsStudio() then -1000 else 1
	if
		not Admin.allowed(player)
		or not item
		or not Validate.integer(target, minimum, 9007199254740991)
		or target == 0
	then
		return false, "대상 UserId와 아이템을 확인해 주세요."
	end
	if type(on) ~= "boolean" or item.kind == "tools" then
		return false, "칭호와 스킨에만 사용할 수 있어요."
	end
	if item.staff then
		return false, "운영자 전용 아이템은 지급할 수 없어요."
	end
	local event = { actor = player.UserId, at = os.time(), action = if on then "grant" else "revoke", item = id }
	return Profile.update(target, function(p)
		if (p.grants[id] == true) ~= on then
			Rules.record(p.audit, event, 60)
		end
		return Economy.grant(p, item, on)
	end)
end

return Admin
