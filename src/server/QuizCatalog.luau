--!strict
-- Only references enter the quiz catalogue. Artwork stays in the participants' private profiles.
local ProfileRules = if script then require(script.Parent.ProfileRules) else require("./ProfileRules")
local Pool = {}
local lifespan = 30 * 86400
local capacity = 96

-- A fresh, per-work consent string makes an old moderation decision unusable after withdrawal.
function Pool.entry(art: any, profiles: any, ticket: string, now: number): any
	local owners, grants = {}, {}
	for _, id in ipairs(art.participants) do
		if id == 0 then
			continue
		end
		local owner = profiles[id]
		if not owner then
			return nil
		end
		local saved = ProfileRules.find(owner, art.id)
		if
			not saved
			or type(saved.quizConsent) ~= "string"
			or saved.pixels ~= art.pixels
			or saved.topicId ~= art.topicId
		then
			return nil
		end
		table.insert(owners, id)
		table.insert(grants, saved.quizConsent)
	end
	if #owners == 0 then
		return nil
	end
	return {
		id = art.id,
		topic = art.topicId,
		owners = owners,
		grants = grants,
		ticket = ticket,
		at = now,
		status = "pending",
		full = #owners == art.mode,
	}
end

function Pool.available(row: any, viewer: number, profile: any, now: number): boolean
	if row.at + lifespan <= now or table.find(row.owners, viewer) then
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
function Pool.resolve(row: any, viewer: number, profile: any, profiles: any, now: number): any
	if not Pool.available(row, viewer, profile, now) then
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
	local groups: { { any } } = { {}, {}, {}, {} }
	for _, row in ipairs(rows) do
		if row.status == "approved" and Pool.available(row, viewer, profile, now) then
			local repeatTopic = recent and table.find(recent, row.topic)
			local list = groups[(if row.full then 1 else 3) + (if repeatTopic then 1 else 0)]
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
function Pool.reveal(row: any, viewers: { [number]: any }, profiles: any, now: number): any
	local art = nil
	for id, profile in pairs(viewers) do
		if not table.find(row.owners, id) then
			art = Pool.resolve(row, id, profile, profiles, now)
			if not art then
				return nil
			end
		end
	end
	return art
end

function Pool.compact(rows: any, now: number)
	for i = #rows, 1, -1 do
		if rows[i].at + lifespan <= now then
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

function Pool.queue(rows: any, entry: any): boolean
	local existing, index = Pool.find(rows, entry.id)
	if existing and index then
		if table.concat(existing.grants, "/") == table.concat(entry.grants, "/") then
			return true
		end
		table.remove(rows, index)
	end
	if #rows >= capacity then
		return false
	end
	table.insert(rows, entry)
	return true
end

function Pool.judge(rows: any, id: string, ticket: string, reviewer: number, accept: boolean): boolean
	local item, index = Pool.find(rows, id)
	if
		not item
		or not index
		or item.ticket ~= ticket
		or item.status == "approved"
		or table.find(item.owners, reviewer)
	then
		return false
	end
	if accept then
		item.status = "approved"
	else
		table.remove(rows, index)
	end
	return true
end

return table.freeze(Pool)
