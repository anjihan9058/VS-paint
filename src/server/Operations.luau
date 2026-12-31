--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Codec = require(Shared.ArtworkCodec)
local Admin = require(script.Parent.AdminService)
local Accounts = require(script.Parent.Accounts)
local Profile = require(script.Parent.ProfileService)
local Rules = require(script.Parent.ProfileRules)
local Commerce = require(script.Parent.MonetizationService)
local Economy = require(script.Parent.Economy)
local Net = require(script.Parent.Network)
local Play = require(script.Parent.PlayService)
local Moderation = require(script.Parent.ModerationService)
local QuizPool = require(script.Parent.QuizPool)
local Quiz = require(script.Parent.QuizService)
local Look = require(script.Parent.LookService)
local log = require(script.Parent.Analytics)

local Operations = {}
local busy: { [Player]: boolean } = {}

local function keyOK(s: any): boolean
	return type(s) == "string" and #s == 36 and string.match(s, "^[%x%-]+$") ~= nil
end

local function resultFor(player: Player, key: any): (any, any)
	if not keyOK(key) then
		return nil, nil
	end
	local m = Play.current(player, key)
	if m and m.state == "Reveal" and workspace:GetServerTimeNow() < m.deadline then
		return m.art, m
	end
	local profile = Profile.get(player.UserId)
	if profile and Play.inLobby(player) then
		local art = Rules.find(profile, key)
		return art, nil
	end
	return nil, nil
end

local function picture(player: Player, art: any, review: boolean)
	local image = Codec.decode(art.pixels)
	if
		not image
		or (art.mode ~= 2 and art.mode ~= 4)
		or (buffer.len(image) ~= 16384 and buffer.len(image) ~= art.mode * 65536)
	then
		Net.notice(player, "그림을 읽을 수 없어요.")
		return
	end
	Net.send(player, "Artwork", {
		id = art.id,
		mode = art.mode,
		topicId = art.topicId,
		participants = art.participants,
		bots = art.bots,
		filled = art.filled,
		pixels = image,
		review = review,
	})
end

local function library()
	Net.listen("SaveArtwork", function(player, key, submit)
		local art, m = resultFor(player, key)
		if not m or not art or m.hidden[player.UserId] or m.reported then
			Net.notice(player, "현재 이 작품은 저장할 수 없어요.", "saveFailed")
			return
		end
		local p = Profile.get(player.UserId)
		local fresh = p and not Rules.find(p, key)
		local ok, msg = Profile.update(player.UserId, function(current)
			return Rules.save(current, art)
		end)
		if ok then
			Accounts.send(player)
			if fresh then
				log(player, "artwork_save")
			end
		end
		Net.notice(player, if ok then "내 작품에 저장했어요." else msg, if ok then "saved" else "saveFailed")
		if ok and fresh and submit == true and not m.reported and not m.hidden[player.UserId] then
			Quiz.afterSave(player, key)
		end
	end)
	-- The round gallery opens every work by itself, so it asks without a message for each refusal.
	Net.listen("OpenArtwork", function(player, key, quiet)
		local art, m = resultFor(player, key)
		if not art or m then
			return
		end
		if not Moderation.allowed(key) then
			if quiet ~= true then
				Net.notice(player, "검토 중이거나 현재 열 수 없는 작품이에요.")
			end
			return
		end
		local current = resultFor(player, key)
		if current and Play.inLobby(player) then
			picture(player, current, false)
		end
	end)
	Net.listen("DeleteArtwork", function(player, key)
		local p = Profile.get(player.UserId)
		if not p or not Play.inLobby(player) or not keyOK(key) or not Rules.find(p, key) then
			return
		end
		local submitted = Rules.find(p, key).quizConsent ~= nil
		local ok, msg = Profile.update(player.UserId, function(current)
			return Rules.delete(current, key)
		end)
		if ok then
			Accounts.send(player)
		end
		if ok and submitted then
			task.spawn(QuizPool.withdraw, key)
		end
		Net.notice(player, if ok then "작품함에서 삭제했어요." else msg, if ok then "deleted" else nil)
	end)
	Net.listen("Report", function(player, key, slot, reason)
		local art, m = resultFor(player, key)
		if not art then
			Net.notice(player, "신고할 수 있는 시간이 지났어요.", "reportFailed")
			return
		end
		local record = require(script.Parent.ModerationRules).prepare(art, player.UserId, slot, reason, os.time())
		if not record then
			return
		end
		if m then
			m.hidden[player.UserId] = true
			m.reported = true
			m.flagged = m.flagged or {}
			m.flagged[slot] = true
		end
		local ok, msg = Moderation.submit(art, player.UserId, slot, reason)
		if art.quizConsent then
			task.spawn(QuizPool.withdraw, key)
		end
		if ok then
			log(player, "report")
		end
		Net.notice(player, msg, if ok then "reported" else "reportFailed")
	end)
	Net.listen("Flag", function(player, code)
		local p = Profile.get(player.UserId)
		if not p or type(code) ~= "string" or #code > 2 or (p.flag or "") == code then
			return
		end
		local ok, msg = Profile.update(player.UserId, function(current)
			return Rules.flag(current, code)
		end)
		if ok then
			Accounts.send(player)
		end
		Net.notice(
			player,
			if not ok then msg elseif code == "" then "국기를 뗐어요." else "이름 옆에 국기를 달았어요."
		)
	end)
	Net.listen("Block", function(player, key, target, enabled)
		local p = Profile.get(player.UserId)
		if
			not p
			or type(target) ~= "number"
			or type(enabled) ~= "boolean"
			or target == 0
			or target == player.UserId
		then
			return
		end
		if enabled then
			local art = resultFor(player, key)
			if not art or not table.find(art.participants, target) then
				return
			end
		elseif not p.blocked[tostring(target)] or not Play.inLobby(player) then
			return
		end
		local ok, msg = Profile.update(player.UserId, function(current)
			return Rules.block(current, target, enabled)
		end)
		if ok then
			Accounts.send(player)
		end
		if enabled then
			Net.notice(
				player,
				if ok then "이 사용자와 다시 매칭되지 않아요." else msg,
				if ok then "blocked" else nil
			)
		else
			Net.notice(player, if ok then "게임 내 차단을 해제했어요." else msg)
		end
	end)
end

local function shop(player: Player, action: any, id: any, value: any)
	if not Play.inLobby(player) or type(action) ~= "string" or not Profile.get(player.UserId) then
		return
	end
	if action == "open" then
		log(player, "shop_view")
		Accounts.refreshRights(player)
		Accounts.send(player)
		return
	end
	if not Admin.ready() or type(id) ~= "string" or #id > 32 then
		Net.notice(player, "상점 정보를 불러오는 중이에요.")
		return
	end
	if action == "pack" then
		local message = Commerce.promptPack(player, id)
		if message ~= "ok" then
			Net.notice(player, message)
		end
		return
	end
	local item = Catalog.byId[id]
	if not item then
		return
	end
	local settings = Admin.settings()
	if action == "prompt" then
		local message = Commerce.prompt(player, item, settings, Profile.get(player.UserId))
		if message ~= "ok" then
			Net.notice(player, message)
		end
		return
	end
	if action ~= "buy" and action ~= "equip" then
		return
	end
	if
		(action == "buy" and (type(value) ~= "number" or not item.cost))
		or (action == "equip" and type(value) ~= "boolean")
	then
		return
	end
	local rights = Accounts.refreshRights(player)
	local spent = false
	local ok, msg = Profile.update(player.UserId, function(p)
		if action == "buy" then
			local before = p.coins
			local bought = Economy.buy(p, item, rights, Admin.settings(), value)
			spent = p.coins < before
			return if bought == "ok" then Economy.equip(p, item, rights, true) else bought
		end
		return Economy.equip(p, item, rights, value)
	end)
	Accounts.send(player)
	if not ok then
		Net.notice(player, msg)
	elseif action == "buy" then
		if spent then
			log(player, "coin_buy", item.id)
		end
		Net.notice(player, item.label .. " 획득! 바로 착용했어요.")
	end
end

local function try(player: Player, id: any)
	local item = type(id) == "string" and Catalog.byId[id]
	if not item or not Play.inLobby(player) or not Profile.get(player.UserId) or not Admin.ready() then
		return
	end
	if not Economy.listing(item, Admin.settings()) then
		return
	end
	local message = Look.try(player, item)
	if message == "ok" then
		log(player, "try_on", item.id)
	else
		Net.notice(player, message)
	end
end

local function dashboard(player: Player)
	Net.send(player, "AdminState", "catalog", Admin.settings(), Commerce.linked)
end

local function admin(player: Player, action: any, key: any, value: any, revision: any)
	if not Admin.allowed(player) or not Play.inLobby(player) or type(action) ~= "string" then
		return
	end
	if action == "open" then
		dashboard(player)
		return
	elseif action == "inbox" then
		local inbox = Moderation.inbox(player, value == true)
		if inbox then
			Net.send(player, "AdminState", "inbox", inbox)
		else
			Net.notice(player, "신고 목록을 불러오지 못했어요.")
		end
		return
	end
	if type(key) ~= "string" or #key > 36 then
		return
	end
	if action == "wear" then
		local item = Catalog.byId[key]
		if type(value) ~= "boolean" or not Profile.get(player.UserId) then
			return
		elseif key == "" and not value then
			Look.borrow(player, nil, false)
		elseif item and item.kind ~= "tools" then
			Look.borrow(player, item, value)
		end
	elseif action == "evidence" and keyOK(key) then
		local art = Moderation.evidence(player, key)
		if art then
			picture(player, art, true)
		else
			Net.notice(player, "검토할 그림을 찾지 못했어요.")
		end
	elseif action == "review" and keyOK(key) then
		local ok = Moderation.review(player, key, value)
		Net.notice(
			player,
			if ok then "검토를 마쳤어요." else "처리에 실패했어요.",
			if ok then "reviewed" else nil
		)
	elseif action == "grant" or action == "revoke" then
		if type(value) == "string" then
			local id, problem = Admin.find(value)
			if not id then
				Net.notice(player, problem)
				return
			end
			value = id
		end
		local ok, reason = Admin.grant(player, value, key, action == "grant")
		if ok then
			local target = Players:GetPlayerByUserId(value)
			if target then
				Accounts.send(target)
			end
		end
		Net.notice(player, if ok then "지급 기록을 저장했어요." else reason)
	elseif action == "price" or action == "list" then
		local ok, reason = Admin.configure(player, action, key, value, revision)
		if ok then
			Accounts.all()
		end
		dashboard(player)
		Net.notice(player, reason)
	end
end

local function serialize(action: (Player, ...any) -> ()): (Player, ...any) -> ()
	return function(player, ...)
		if busy[player] then
			Net.notice(player, "이전 요청을 처리하고 있어요.")
			return
		end
		busy[player] = true
		local ok, problem = pcall(action, player, ...)
		busy[player] = nil
		if not ok then
			warn("[HalfDraw] Operation failed", problem)
			Net.notice(player, "요청을 처리하지 못했어요. 다시 시도해 주세요.")
		end
	end
end

function Operations.start()
	library()
	Net.listen("Shop", serialize(shop))
	Net.listen("TryOn", try)
	Net.listen("Admin", serialize(admin))
	task.spawn(function()
		local tickCount = 0
		while true do
			task.wait(60)
			tickCount += 1
			if Admin.refresh() then
				Accounts.all()
			end
			if tickCount % 5 == 1 then
				Moderation.sweep()
			end
		end
	end)
end

return Operations
