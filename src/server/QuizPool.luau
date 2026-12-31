--!strict
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(Shared.Topics)
local Codec = require(Shared.ArtworkCodec)
local Artist = require(Shared.BotArtist)
local Math = require(Shared.CanvasMath)
local Store = require(script.Parent.Storage)
local Profile = require(script.Parent.ProfileService)
local Rules = require(script.Parent.ProfileRules)
local Review = require(script.Parent.ModerationService)
local Catalog = require(script.Parent.QuizCatalog)
local Honor = require(script.Parent.HonorRules)
local Curation = require(script.Parent.QuizCuration)
local Pool = {}
local index = "quiz/references-v1"
local failure = "퀴즈 목록에 연결할 수 없어요. 잠시 후 다시 시도해 주세요."

local function edit(callback: (any) -> boolean): (boolean, any)
	local stamp = os.time()
	local ok, value = Store.update(index, function(old)
		local list = old or {}
		Catalog.compact(list, stamp)
		if not callback(list) then
			return nil
		end
		return list
	end, nil)
	return ok and value ~= nil, value
end

local function owners(ids: { number }): any
	local profiles = {}
	for _, id in ipairs(ids) do
		if id == 0 then
			continue
		end
		local p = Profile.get(id)
		if not p then
			local ok, saved = Store.read("u/" .. id)
			if not ok or not Rules.valid(saved) then
				return nil
			end
			p = saved
		end
		profiles[id] = p
	end
	return profiles
end

function Pool.withdraw(id: string)
	local ok = edit(function(rows)
		return Catalog.withdraw(rows, id)
	end)
	return ok
end

-- Can also credit an offline author. A failed write can be recovered from the approved
-- reference on the next join, even if the approving server is no longer running.
function Pool.credit(id: number, row: any): boolean
	local ok = Profile.update(id, function(p)
		return Curation.grant(p, id, row)
	end)
	return ok
end

function Pool.collect(id: number): number
	local profile = Profile.get(id)
	if not profile then
		return 0
	end
	local rows = nil
	local paid = 0
	for _, art in ipairs(profile.works) do
		if not art.quizConsent or art.quizBonus then
			continue
		end
		if not rows then
			local ok, list = Store.read(index)
			if not ok or not list then
				break
			end
			rows = list
		end
		local row = Catalog.find(rows, art.id)
		if row and row.status == "approved" and row.at + 30 * 86400 > os.time() and Pool.credit(id, row) then
			paid += 1
		end
	end
	return paid
end

-- Consent never travels from one saved copy to the other participants' copies.
function Pool.share(player: Player, id: string, enable: boolean): (string, any?)
	local p = Profile.get(player.UserId)
	local art = p and Rules.find(p, id)
	if not art or not table.find(art.participants, player.UserId) then
		return "저장한 내 작품만 출품할 수 있어요.", nil
	end
	local quality = "inspect"
	if enable then
		quality = Curation.screen(art, Codec.decode(art.pixels))
		if quality == "invalid" or quality == "empty" then
			return "빈칸이나 단색 조각이 있어요. 모두 그림을 그린 작품을 골라 주세요.", nil
		end
	end
	if enable and not Review.allowed(id) then
		return "검토 중이거나 공개할 수 없는 그림이에요.", nil
	end
	local version = HttpService:GenerateGUID(false)
	local ok, msg, saved = Profile.update(player.UserId, function(current)
		local item = Rules.find(current, id)
		if not item then
			return "내 작품을 다시 확인해 주세요."
		end
		if enable then
			item.quizConsent = item.quizConsent or version
			item.quizCredit = true
		else
			item.quizConsent = nil
			item.quizCredit = nil
		end
		return "ok"
	end)
	if not ok then
		return msg, nil
	end
	if not enable then
		Pool.withdraw(id)
		return "동의를 취소했어요. 새 문제에 나오지 않아요.", nil
	end
	local profiles = owners(art.participants)
	if not profiles then
		return "동의를 저장했어요. 팀원 확인은 다시 시도해 주세요.", nil
	end
	profiles[player.UserId] = saved
	local entry = Catalog.entry(art, profiles, version, os.time())
	if not entry then
		return "동의 완료! 팀원 모두 저장하고 동의하면 심사에 올라가요.", nil
	end
	Curation.classify(entry, profiles, quality)
	local added, rows = edit(function(list)
		return Catalog.queue(list, entry)
	end)
	if not added then
		return "심사 목록에 등록하지 못했어요. 반려 여부와 목록 상태를 확인해 주세요.", nil
	end
	local savedRow = Catalog.find(rows, id)
	if savedRow and savedRow.status == "approved" then
		return "퀴즈 채택! 다른 플레이어에게 익명으로 출제돼요.", savedRow
	end
	return "출품 완료! 운영자 확인을 기다리고 있어요.", nil
end

function Pool.candidates(player: Player, roll: (number) -> number, recent: { number }): { any }
	local ok, rows = Store.read(index)
	local p = Profile.get(player.UserId)
	if not ok or not rows or not p then
		return {}
	end
	return Catalog.list(rows, player.UserId, p, os.time(), roll, recent)
end

local function load(row: any, viewers: { [number]: any }, kept: boolean?): any
	if not Topics[row.topic] then
		return nil
	end
	local profiles = owners(row.owners)
	if not profiles then
		return nil
	end
	local art = Catalog.reveal(row, viewers, profiles, os.time(), kept)
	if not art or not Review.allowed(row.id) then
		return nil
	end
	local pixels = Codec.decode(art.pixels)
	if not pixels or (art.mode ~= 2 and art.mode ~= 4) then
		return nil
	end
	if buffer.len(pixels) ~= 16384 and buffer.len(pixels) ~= art.mode * 65536 then
		return nil
	end
	return {
		pixels = pixels,
		encoded = art.pixels,
		mode = art.mode,
		topic = row.topic,
		source = if row.full then "people" else "mixed",
		row = row,
		profiles = profiles,
	}
end

local function inspect(row: any, player: Player): any
	local p = Profile.get(player.UserId)
	local kept = row.status == "flagged"
	if not p or not Catalog.available(row, player.UserId, p, os.time(), kept) then
		return nil
	end
	return load(row, { [player.UserId] = p }, kept)
end

-- A drawing for when there is no entry to show: two halves that do not quite meet, like a real round.
function Pool.bot(topic: number, random: Random): any
	local function nextNumber(): number
		return random:NextNumber()
	end
	local pieces = { Artist.quizTile(topic, 1, nextNumber), Artist.quizTile(topic, 2, nextNumber) }
	return { pixels = Math.compose(2, pieces), topic = topic, mode = 2, source = "bot" }
end

-- One picture for everybody at the plaza board. Tries a few entries, then leaves the question to a bot.
function Pool.shared(viewers: { [number]: any }, roll: (number) -> number, recent: { number }): any
	local ok, rows = Store.read(index)
	if not ok or not rows then
		return nil
	end
	for i, row in ipairs(Catalog.crowd(rows, viewers, os.time(), roll, recent)) do
		if i > 3 then
			break
		end
		local art = load(row, viewers)
		if art then
			return art
		end
	end
	return nil
end

-- Counts recommendations from the plaza and the hall on the entries. The hall hangs the most recommended ones.
function Pool.cheer(votes: { { row: any, count: number } }): boolean
	local week = Honor.week(os.time())
	local ok = edit(function(rows)
		local found = false
		for _, vote in ipairs(votes) do
			local entry = Catalog.find(rows, vote.row.id)
			if entry and entry.ticket == vote.row.ticket then
				Catalog.cheer(entry, vote.count, week)
				found = true
			end
		end
		return found
	end)
	return ok
end

function Pool.like(row: any, count: number): boolean
	return Pool.cheer({ { row = row, count = count } })
end

-- Entries for the hall, best first: of all time and of this week. Nil when the list cannot be read.
function Pool.ranked(): ({ any }?, { any })
	local ok, rows = Store.read(index)
	if not ok then
		return nil, {}
	end
	local list = rows or {}
	return Catalog.ranked(list), Catalog.ranked(list, Honor.week(os.time()))
end

-- One drawing for the hall wall. Consent, blocks and reports are checked again. Blocks between a visitor and
-- the artists are up to the caller, because one wall serves everybody.
function Pool.exhibit(row: any): any
	return load(row, { [0] = { blocked = {} } }, true)
end

function Pool.next(player: Player, round: any): any
	if #round.pool == 0 then
		return nil
	end
	-- At most one index refresh per question, including when several submissions were revoked.
	local ok, rows = Store.read(index)
	if not ok or not rows then
		return nil
	end
	while #round.pool > 0 do
		local row = table.remove(round.pool, 1)
		if round.used[row.topic] then
			continue
		end
		-- Check the ticket again after a report or a decision on a different server.
		local fresh = Catalog.find(rows, row.id)
		if fresh and fresh.ticket == row.ticket and fresh.status == "approved" then
			local art = inspect(fresh, player)
			if art then
				return art
			end
		end
	end
	return nil
end

function Pool.inbox(player: Player): (any, string?)
	local ok, rows = Store.read(index)
	if not ok then
		return nil, failure
	end
	for _, status in ipairs({ "flagged", "pending" }) do
		for _, row in ipairs(rows or {}) do
			if row.status == status then
				local art = inspect(row, player)
				if art then
					return art, nil
				end
			end
		end
	end
	return nil, "현재 심사할 작품이 없어요."
end

function Pool.judge(player: Player, row: any, accept: boolean): (string, any?)
	if accept and not inspect(row, player) then
		return "작품 동의나 공개 상태가 바뀌었어요.", nil
	end
	local now = os.time()
	local ok, rows = edit(function(list)
		return Catalog.judge(list, row.id, row.ticket, player.UserId, accept, now)
	end)
	if not ok then
		return "이미 처리됐거나 목록을 불러올 수 없어요.", nil
	end
	if not accept then
		if row.status == "flagged" then
			for _, id in ipairs(row.owners) do
				task.spawn(function()
					Profile.update(id, function(p)
						p.quizHoldUntil = now + 30 * 86400
						p.quizReviewedUntil = nil
						return "ok"
					end)
				end)
			end
		end
		return "퀴즈 목록에서 제외했어요.", nil
	end
	local approved = Catalog.find(rows, row.id)
	return "퀴즈 출품을 승인했어요.", approved
end

function Pool.flag(row: any): boolean
	local fresh = HttpService:GenerateGUID(false)
	local ok = edit(function(rows)
		local entry = Catalog.find(rows, row.id)
		if not entry or entry.ticket ~= row.ticket or entry.status ~= "approved" then
			return false
		end
		entry.status = "flagged"
		entry.flaggedAt = os.time()
		entry.ticket = fresh
		entry.automatic = nil
		return true
	end)
	return ok
end

return table.freeze(Pool)
