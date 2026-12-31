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
local Pool = {}
local index = "quiz/references-v1"
local failure = "퀴즈 목록에 연결할 수 없어요. 잠시 후 다시 시도해 주세요."

local function edit(callback: (any) -> boolean): boolean
	local stamp = os.time()
	local ok, value = Store.update(index, function(old)
		local list = old or {}
		Catalog.compact(list, stamp)
		if not callback(list) then
			return nil
		end
		return list
	end, nil)
	return ok and value ~= nil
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
	return edit(function(rows)
		local _, pos = Catalog.find(rows, id)
		if pos then
			table.remove(rows, pos)
		end
		return pos ~= nil
	end)
end

-- Consent never travels from one saved copy to the other participants' copies.
function Pool.share(player: Player, id: string, enable: boolean): string
	local p = Profile.get(player.UserId)
	local art = p and Rules.find(p, id)
	if not art or not table.find(art.participants, player.UserId) then
		return "저장한 내 작품만 출품할 수 있어요."
	end
	if enable and not Review.allowed(id) then
		return "검토 중이거나 공개할 수 없는 그림이에요."
	end
	local version = HttpService:GenerateGUID(false)
	local ok, msg, saved = Profile.update(player.UserId, function(current)
		local item = Rules.find(current, id)
		if not item then
			return "내 작품을 다시 확인해 주세요."
		end
		if enable then
			item.quizConsent = item.quizConsent or version
		else
			item.quizConsent = nil
		end
		return "ok"
	end)
	if not ok then
		return msg
	end
	if not enable then
		Pool.withdraw(id)
		return "동의를 취소했어요. 새 문제에 나오지 않아요."
	end
	local profiles = owners(art.participants)
	if not profiles then
		return "동의를 저장했어요. 팀원 확인은 다시 시도해 주세요."
	end
	profiles[player.UserId] = saved
	local entry = Catalog.entry(art, profiles, version, os.time())
	if not entry then
		return "동의 완료! 팀원 모두 저장하고 동의하면 심사에 올라가요."
	end
	local added = edit(function(rows)
		return Catalog.queue(rows, entry)
	end)
	return if added
		then "출품 동의 완료! 승인 후 익명으로 출제돼요."
		else "심사 목록이 가득 찼거나 연결할 수 없어요. 나중에 다시 신청해 주세요."
end

function Pool.candidates(player: Player, roll: (number) -> number, recent: { number }): { any }
	local ok, rows = Store.read(index)
	local p = Profile.get(player.UserId)
	if not ok or not rows or not p then
		return {}
	end
	return Catalog.list(rows, player.UserId, p, os.time(), roll, recent)
end

local function load(row: any, viewers: { [number]: any }): any
	if not Topics[row.topic] then
		return nil
	end
	local profiles = owners(row.owners)
	if not profiles then
		return nil
	end
	local art = Catalog.reveal(row, viewers, profiles, os.time())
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
		mode = art.mode,
		topic = row.topic,
		source = if row.full then "people" else "mixed",
		row = row,
		profiles = profiles,
	}
end

local function inspect(row: any, player: Player): any
	local p = Profile.get(player.UserId)
	if not p or not Catalog.available(row, player.UserId, p, os.time()) then
		return nil
	end
	return load(row, { [player.UserId] = p })
end

-- Keep the drawing cues. The match bot may omit lines or switch colours for comedy.
function Pool.bot(topic: number, random: Random): any
	local function nextNumber(): number
		return random:NextNumber(0.4, 0.6)
	end
	local pieces = { Artist.tile(topic, 2, 1, nextNumber), Artist.tile(topic, 2, 2, nextNumber) }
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

-- Counts plaza recommendations on the entry, so well-liked drawings can be picked out later.
function Pool.like(row: any, count: number): boolean
	return edit(function(rows)
		local entry = Catalog.find(rows, row.id)
		if not entry or entry.ticket ~= row.ticket then
			return false
		end
		entry.likes = (entry.likes or 0) + count
		return true
	end)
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
	for _, row in ipairs(rows or {}) do
		if row.status ~= "approved" then
			local art = inspect(row, player)
			if art then
				return art, nil
			end
		end
	end
	return nil, "현재 심사할 작품이 없어요."
end

function Pool.judge(player: Player, row: any, accept: boolean): string
	if accept and not inspect(row, player) then
		return "작품 동의나 공개 상태가 바뀌었어요."
	end
	local ok = edit(function(rows)
		return Catalog.judge(rows, row.id, row.ticket, player.UserId, accept)
	end)
	if not ok then
		return "이미 처리됐거나 목록을 불러올 수 없어요."
	end
	return if accept then "퀴즈 출품을 승인했어요." else "퀴즈 목록에서 제외했어요."
end

function Pool.flag(row: any): boolean
	local fresh = HttpService:GenerateGUID(false)
	return edit(function(rows)
		local entry = Catalog.find(rows, row.id)
		if not entry or entry.ticket ~= row.ticket or entry.status ~= "approved" then
			return false
		end
		entry.status = "flagged"
		entry.ticket = fresh
		return true
	end)
end

return table.freeze(Pool)
