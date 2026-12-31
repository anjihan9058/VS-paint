--!strict
-- Only references enter the quiz catalogue. Artwork stays in the participants' private profiles.
local ProfileRules = if script then require(script.Parent.ProfileRules) else require("./ProfileRules")
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Topics = if shared then require(shared.TopicRules) else require("../shared/TopicRules")
local Pool = {}
local lifespan = 30 * 86400
local capacity = 256

-- A fresh, per-work consent string makes an old moderation decision unusable after withdrawal.
function Pool.entry(art: any, profiles: any, ticket: string, now: number): any
	if (art.mode ~= 2 and art.mode ~= 4) or #art.participants ~= art.mode then
		return nil
	end
	local owners, grants, named = {}, {}, {}
	for _, id in ipairs(art.participants) do
		if id == 0 then
			continue
		end
		local owner = profiles[id]
		if not owner or table.find(owners, id) then
			return nil
		end
		local saved = ProfileRules.find(owner, art.id)
		if
			not saved
			or type(saved.quizConsent) ~= "string"
			or saved.mode ~= art.mode
			or table.concat(saved.participants, "/") ~= table.concat(art.participants, "/")
			or saved.pixels ~= art.pixels
			or saved.topicId ~= art.topicId
		then
			return nil
		end
		table.insert(owners, id)
		table.insert(grants, saved.quizConsent)
		-- Only a consent given after the Hall of Fame was mentioned lets a name appear there.
		if saved.quizCredit == true then
			table.insert(named, id)
		end
	end
	if #owners == 0 then
		return nil
	end
	return {
		id = art.id,
		topic = art.topicId,
		owners = owners,
		grants = grants,
		named = named,
		ticket = ticket,
		at = now,
		status = "pending",
		full = #owners == art.mode,
	}
end

-- `kept` is for drawings that hang in the Hall of Fame or wait for a second review. They outlive the quiz.
function Pool.available(row: any, viewer: number, profile: any, now: number, kept: boolean?): boolean
	if (not kept and row.at + lifespan <= now) or table.find(row.owners, viewer) then
		return false
	end
	for _, id in ipairs(row.owners) do
		if profile.blocked[tostring(id)] then
			return false
		end
	end
	return true
end

-- Require all authors' current consent, both directions of blocking, and the original saved work.
function Pool.resolve(row: any, viewer: number, profile: any, profiles: any, now: number, kept: boolean?): any
	if not Pool.available(row, viewer, profile, now, kept) then
		return nil
	end
	local picture
	for i, id in ipairs(row.owners) do
		local p = profiles[id]
		if not p or p.blocked[tostring(viewer)] then
			return nil
		end
		local art = ProfileRules.find(p, row.id)
		if
			not art
			or art.quizConsent ~= row.grants[i]
			or art.topicId ~= row.topic
			or (picture and picture.pixels ~= art.pixels)
		then
			return nil
		end
		picture = art
	end
	return picture
end

function Pool.list(
	rows: any,
	viewer: number,
	profile: any,
	now: number,
	roll: (number) -> number,
	recent: { number }?
): { any }
	-- Prefer fresh subjects inside each author group, even across consecutive games.
	local groups: { { any } } = { {}, {}, {}, {}, {}, {}, {}, {} }
	for _, row in ipairs(rows) do
		if row.status == "approved" and Pool.available(row, viewer, profile, now) then
			local repeatTopic = recent and table.find(recent, row.topic)
			local simple = row.topic < Topics.firstFunny
			local list =
				groups[(if row.full then 1 else 5) + (if repeatTopic then 2 else 0) + (if simple then 1 else 0)]
			table.insert(list, roll(#list + 1), row)
		end
	end
	local sorted = {}
	for _, group in ipairs(groups) do
		for _, row in ipairs(group) do
			table.insert(sorted, row)
		end
	end
	return sorted
end

-- Drawings a whole crowd can guess together: nobody there has blocked an artist, and somebody there did not draw it.
-- A theme that was just on the board waits, so a short list does not repeat one drawing over and over.
function Pool.crowd(
	rows: any,
	viewers: { [number]: any },
	now: number,
	roll: (number) -> number,
	recent: { number }
): { any }
	local fit = {}
	for _, row in ipairs(rows) do
		-- Held and declined rows keep no theme and no artists.
		if row.status ~= "approved" then
			continue
		end
		local guests, clear = 0, not table.find(recent, row.topic)
		for id, profile in pairs(viewers) do
			if not table.find(row.owners, id) then
				guests += 1
				clear = clear and Pool.available(row, id, profile, now)
			end
		end
		if guests > 0 and clear then
			table.insert(fit, row)
		end
	end
	-- Zero is nobody's id, so this only sorts.
	return Pool.list(fit, 0, { blocked = {} }, now, roll)
end

-- The original, checked against every guest in the crowd.
function Pool.reveal(row: any, viewers: { [number]: any }, profiles: any, now: number, kept: boolean?): any
	local art = nil
	for id, profile in pairs(viewers) do
		if not table.find(row.owners, id) then
			art = Pool.resolve(row, id, profile, profiles, now, kept)
			if not art then
				return nil
			end
		end
	end
	return art
end

-- Recommended drawings, most first. With a week number, only what that week added counts.
function Pool.ranked(rows: any, week: number?): { any }
	local list = {}
	local function score(row: any): number
		if week then
			return if row.week == week then row.weekLikes or 0 else 0
		end
		return row.likes or 0
	end
	for _, row in ipairs(rows) do
		if row.status == "approved" and score(row) > 0 then
			table.insert(list, row)
		end
	end
	table.sort(list, function(a, b)
		local left, right = score(a), score(b)
		if left ~= right then
			return left > right
		end
		-- On a tie whoever got there first keeps the place.
		return if a.at ~= b.at then a.at < b.at else a.id < b.id
	end)
	return list
end

function Pool.cheer(row: any, count: number, week: number)
	row.likes = (row.likes or 0) + count
	row.weekLikes = (if row.week == week then row.weekLikes or 0 else 0) + count
	row.week = week
end

-- The most recommended drawings stay on the list for the Hall of Fame.
local function treasured(rows: any): { [string]: boolean }
	local keep: { [string]: boolean } = {}
	for i, row in ipairs(Pool.ranked(rows)) do
		if i <= Config.Exhibit.Keep then
			keep[row.id] = true
		end
	end
	return keep
end

function Pool.compact(rows: any, now: number)
	local keep = treasured(rows)
	for i = #rows, 1, -1 do
		local row = rows[i]
		-- One report must not take a hall drawing away for good, so it waits for its review as well.
		local waiting = row.status == "flagged" and (row.likes or 0) > 0 and (row.flaggedAt or row.at) + lifespan > now
		if row.at + lifespan <= now and not keep[row.id] and not waiting then
			table.remove(rows, i)
		end
	end
end

function Pool.find(rows: any, key: string): (any, number?)
	for i, row in ipairs(rows) do
		if row.id == key then
			return row, i
		end
	end
	return nil, nil
end

-- A report must survive a withdraw/re-submit cycle, without retaining the authors' IDs.
function Pool.withdraw(rows: any, id: string): boolean
	local row, index = Pool.find(rows, id)
	if not index then
		return false
	end
	if row.status == "flagged" or row.status == "hold" or row.status == "declined" then
		rows[index] = { id = row.id, at = row.at, status = if row.status == "declined" then "declined" else "hold" }
	else
		table.remove(rows, index)
	end
	return true
end

function Pool.queue(rows: any, entry: any): boolean
	local existing, index = Pool.find(rows, entry.id)
	if existing and index then
		if existing.status == "declined" then
			return false
		end
		if existing.grants and table.concat(existing.grants, "/") == table.concat(entry.grants, "/") then
			existing.named = entry.named
			return true
		end
		if existing.status == "hold" or existing.status == "flagged" then
			entry = table.clone(entry)
			entry.status = "flagged"
			entry.automatic = nil
		end
		table.remove(rows, index)
	end
	if #rows >= capacity then
		-- Rotate the oldest approved sample, never an unresolved report or a drawing the hall may be showing.
		local oldest = nil
		local keep = treasured(rows)
		for i, item in ipairs(rows) do
			if
				item.status == "approved"
				and not keep[item.id]
				and item.at + 86400 <= entry.at
				and (not oldest or item.at < rows[oldest].at)
			then
				oldest = i
			end
		end
		if not oldest then
			return false
		end
		table.remove(rows, oldest)
	end
	table.insert(rows, entry)
	return true
end

function Pool.judge(rows: any, id: string, ticket: string, reviewer: number, accept: boolean, now: number?): boolean
	local item, index = Pool.find(rows, id)
	if
		not item
		or not index
		or item.ticket ~= ticket
		or (item.status ~= "pending" and item.status ~= "flagged")
		or table.find(item.owners, reviewer)
	then
		return false
	end
	if accept then
		item.status = "approved"
		item.automatic = nil
		item.reviewedAt = now or item.at
	else
		rows[index] = { id = item.id, at = now or item.at, status = "declined" }
	end
	return true
end

return table.freeze(Pool)
