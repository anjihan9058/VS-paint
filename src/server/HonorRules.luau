--!strict
-- Recommendations and round wins. Pure functions, so the tests run outside Roblox.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Rules = {}

-- Korean calendar: days start at midnight and weeks on Monday, both in UTC+9.
function Rules.day(now: number): number
	return math.floor((now + 32400) / 86400)
end

function Rules.week(now: number): number
	return math.floor((Rules.day(now) + 3) / 7)
end

-- One vote per player and round, always for another person's region.
function Rules.vote(m: any, id: number, slot: any): boolean
	if type(slot) ~= "number" or m.bots or m.state ~= "Reveal" or m.votes[id] then
		return false
	end
	if not table.find(m.art.participants, id) or id == 0 or (m.flagged and m.flagged[slot]) then
		return false
	end
	local target = m.art.participants[slot]
	if not target or target == 0 or target == id or (m.eligible and not m.eligible[slot]) then
		return false
	end
	m.votes[id] = slot
	return true
end

function Rules.count(m: any): { number }
	local totals = table.create(m.mode, 0)
	for _, slot in pairs(m.votes) do
		totals[slot] += 1
	end
	return totals
end

-- The best region of a four-player round needs at least two votes and no tie.
function Rules.best(totals: { number }): number?
	local top, slot, tied = 0, nil, false
	for i, n in ipairs(totals) do
		if n > top then
			top, slot, tied = n, i, false
		elseif n == top then
			tied = true
		end
	end
	return if #totals == 4 and top >= 2 and not tied then slot else nil
end

-- Who gets what once the round is over. A reported region earns nothing.
function Rules.settle(m: any): { { id: number, voters: { number }, win: boolean } }
	local best = Rules.best(Rules.count(m))
	local gifts = {}
	for slot, id in ipairs(m.art.participants) do
		local voters = {}
		for voter, choice in pairs(m.votes) do
			if choice == slot then
				table.insert(voters, voter)
			end
		end
		if id ~= 0 and #voters > 0 and not (m.flagged and m.flagged[slot]) then
			table.insert(gifts, { id = id, voters = voters, win = slot == best })
		end
	end
	return gifts
end

-- Counts at most a few recommendations per day from the same person, so friends cannot farm each other.
function Rules.apply(p: any, key: string, voters: { number }, win: boolean, now: number): string
	local fame = p.fame or { week = 0, likes = 0, day = 0, from = {}, keys = {} }
	p.fame = fame
	if table.find(fame.keys, key) then
		return "ok"
	end
	if #fame.keys >= 32 then
		table.remove(fame.keys, 1)
	end
	table.insert(fame.keys, key)
	local day, week = Rules.day(now), Rules.week(now)
	if fame.day ~= day then
		fame.day = day
		fame.from = {}
	end
	if fame.week ~= week then
		fame.week = week
		fame.likes = 0
	end
	local gain = 0
	for _, voter in ipairs(voters) do
		local from = tostring(voter)
		local used = fame.from[from] or 0
		if used < Config.LikesPerPair then
			fame.from[from] = used + 1
			gain += 1
		end
	end
	fame.likes += gain
	p.coins += gain * Config.LikeCoins
	p.stats.likes = (p.stats.likes or 0) + gain
	p.stats.wins = (p.stats.wins or 0) + (if win then 1 else 0)
	return "ok"
end

-- Nobody has votes yet on a Monday morning, so last week's winners keep the podium until somebody does.
function Rules.winners(week: { any }, last: { any }): ({ any }, boolean)
	if #week > 0 or #last == 0 then
		return week, false
	end
	return last, true
end

-- This week's total, or zero when the saved number is from an earlier week.
function Rules.weekly(p: any, now: number): number
	local fame = p.fame
	return if fame and fame.week == Rules.week(now) then fame.likes else 0
end

return table.freeze(Rules)
