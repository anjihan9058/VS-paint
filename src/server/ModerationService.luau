--!strict
local Store = require(script.Parent.Storage)
local Rules = require(script.Parent.ModerationRules)
local Admin = require(script.Parent.AdminAccess)
local Players = game:GetService("Players")
local Moderation = {}

local pages: { [number]: any } = {}
local sweeping: any = nil
local localHold: { [string]: number } = {}
local retention = 30 * 86400

function Moderation.submit(art: any, userId: number, slot: number, reason: number): (boolean, string)
	local record = Rules.prepare(art, userId, slot, reason, os.time())
	if not record then
		return false, "신고할 영역과 사유를 선택해 주세요."
	end
	localHold[art.id] = os.time()
	local authors = {}
	for _, authorId in ipairs(art.participants) do
		if authorId > 0 then
			table.insert(authors, authorId)
		end
	end
	local ok, data = Store.update("r/" .. art.id, function(old)
		return Rules.merge(old, art, record)
	end, authors)
	if ok and data then
		return true, "작품을 숨기고 신고를 접수했어요."
	end
	return false, "작품을 숨겼어요. 신고 저장에 실패했으니 다시 시도해 주세요."
end

function Moderation.allowed(key: string): boolean
	if localHold[key] then
		return false
	end
	local ok, incident = Store.read("r/" .. key)
	if not ok or incident then
		return false
	end
	local readable, removed = Store.read("h/" .. key)
	return readable and removed == nil
end

-- A removal marker has no pixels, display names or participant list.
local function resolve(id: string, actor: number, hide: boolean): boolean
	local status = if hide then "hidden" else "dismissed"
	local now = os.time()
	local ok, current = Store.update("r/" .. id, function(old)
		if not old then
			return nil
		end
		if old.status == "pending" then
			return { id = id, status = status, actor = actor, created = old.created, at = now }
		end
		return old
	end, nil)
	if not ok or not current then
		return false
	end
	if current.status == "hidden" then
		local stored = Store.update("h/" .. id, function()
			return { removed = true }
		end, nil)
		if not stored then
			return false
		end
	end
	if Store.remove("r/" .. id) then
		localHold[id] = nil
		return current.status == status
	end
	return false
end

function Moderation.review(player: Player, id: string, hide: boolean): boolean
	return Admin.allowed(player) and type(hide) == "boolean" and resolve(id, player.UserId, hide)
end

function Moderation.inbox(player: Player, more: boolean): any
	if not Admin.allowed(player) then
		return nil
	end
	local ok, page = Store.scan("r/", if more then pages[player.UserId] else nil)
	if not ok then
		return nil
	end
	pages[player.UserId] = page.nextPage
	local rows = {}
	for _, key in ipairs(page.names) do
		local success, incident = Store.read(key)
		if success and incident and incident.status == "pending" then
			table.insert(rows, { id = incident.id, created = incident.created, reports = incident.reports })
		end
	end
	return { rows = rows, more = page.nextPage ~= nil }
end

function Moderation.evidence(player: Player, key: string): any
	if not Admin.allowed(player) then
		return nil
	end
	local ok, entry = Store.read("r/" .. key)
	if ok and entry and entry.status == "pending" and os.time() - entry.created < retention then
		return entry.art
	end
	return nil
end

function Moderation.sweep()
	for key, stamp in pairs(localHold) do
		if stamp + 3600 < os.time() then
			localHold[key] = nil
		end
	end
	local ok, page = Store.scan("r/", sweeping)
	if not ok then
		sweeping = nil
		return
	end
	sweeping = page.nextPage
	for _, key in ipairs(page.names) do
		local success, entry = Store.read(key)
		if success and entry and (entry.status ~= "pending" or os.time() - entry.created >= retention) then
			resolve(entry.id, 0, true)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	pages[player.UserId] = nil
end)

return Moderation
