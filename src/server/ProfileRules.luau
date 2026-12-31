--!strict
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Codec = if shared then require(shared.ArtworkCodec) else require("../shared/ArtworkCodec")
local Flags = if shared then require(shared.Flags) else require("../shared/Flags")
local Rules = {}

function Rules.make(): any
	return {
		version = 1,
		revision = 0,
		coins = 0,
		unlockedCosmetics = {},
		grants = {},
		equipped = {},
		stats = { completed = 0, squad = 0 },
		blocked = {},
		works = {},
		awards = {},
		audit = {},
	}
end

function Rules.valid(p: any): boolean
	if type(p) ~= "table" or p.version ~= 1 or type(p.coins) ~= "number" or type(p.revision) ~= "number" then
		return false
	end
	for _, key in ipairs({ "unlockedCosmetics", "grants", "equipped", "stats", "blocked", "works", "awards", "audit" }) do
		if type(p[key]) ~= "table" then
			return false
		end
	end
	return #p.works <= Config.MaxSaved and type(p.stats.completed) == "number" and type(p.stats.squad) == "number"
end

function Rules.record(list: { any }, event: any, limit: number)
	if #list >= limit then
		table.remove(list, 1)
	end
	table.insert(list, event)
end

function Rules.reward(p: any, key: string, mode: number, achieved: boolean?): string
	if not table.find(p.awards, key) then
		Rules.record(p.awards, key, 32)
		p.coins += Config.Reward
		if achieved then
			p.coins += Config.ChallengeBonus
			p.stats.challenges = (p.stats.challenges or 0) + 1
		end
		p.stats.completed += 1
		if mode == 4 then
			p.stats.squad += 1
		end
	end
	return "ok"
end

-- Someone who has never been in a round. Their first one starts by itself.
function Rules.first(p: any): boolean
	return p.started ~= true and p.stats.completed == 0
end

function Rules.find(p: any, key: string): (any, number?)
	for index, item in ipairs(p.works) do
		if item.id == key then
			return item, index
		end
	end
	return nil, nil
end

function Rules.save(p: any, art: any): string
	if Rules.find(p, art.id) then
		return "ok"
	end
	if #p.works >= Config.MaxSaved then
		return "작품함이 가득 찼어요. 한 장을 지우고 다시 시도해 주세요."
	end
	if type(art.pixels) ~= "string" or #art.pixels > Codec.maxBytes then
		return "작품 크기를 확인할 수 없어요."
	end
	table.insert(p.works, 1, art)
	return "ok"
end

function Rules.delete(p: any, key: string): string
	local _, index = Rules.find(p, key)
	if index then
		table.remove(p.works, index)
	end
	return "ok"
end

function Rules.block(p: any, target: number, enabled: boolean): string
	local key = tostring(target)
	if enabled and not p.blocked[key] then
		local n = 0
		for _ in pairs(p.blocked) do
			n += 1
		end
		if n >= Config.BlockLimit then
			return "차단 목록이 가득 찼어요. 설정에서 정리해 주세요."
		end
	end
	p.blocked[key] = if enabled then true else nil
	return "ok"
end

-- The flag a player chose to show beside their name. An empty code takes it off.
function Rules.flag(p: any, code: any): string
	if code ~= "" and not Flags.name(code) then
		return "고를 수 없는 국기예요."
	end
	p.flag = if code == "" then nil else code
	return "ok"
end

function Rules.catalog(p: any): { any }
	local items = {}
	for _, art in ipairs(p.works) do
		table.insert(items, {
			id = art.id,
			topicId = art.topicId,
			created = art.created,
			mode = art.mode,
			shared = art.quizConsent ~= nil,
			quizBonus = art.quizBonus,
		})
	end
	return items
end

return table.freeze(Rules)
