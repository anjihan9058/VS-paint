--!strict
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Challenge = if shared then require(shared.Challenge) else require("../shared/Challenge")
local TopicRules = if shared then require(shared.TopicRules) else require("../shared/TopicRules")
local Match = {}

-- Immutable slot order is also the order of composition and report attribution.
function Match.new(ids: { number }, key: string, topic: number, now: number, random: (number) -> number): any
	local slots = table.clone(ids)
	for i = #slots, 2, -1 do
		local j = random(i)
		slots[i], slots[j] = slots[j], slots[i]
	end
	local regions: { [number]: number } = {}
	for slot, id in ipairs(slots) do
		regions[id] = slot
	end
	return {
		id = key,
		mode = #ids,
		topicId = topic,
		challenge = random(#Challenge.goals),
		state = "Preparing",
		deadline = now + Config.Prepare,
		participants = slots,
		regions = regions,
		left = {},
		missing = false,
		boards = {},
		reactions = {},
		hidden = {},
	}
end

-- Try the random pick first, then minimise repeats across the party.
function Match.rotateChallenge(m: any, previous: { [number]: number })
	local best, least = m.challenge, math.huge
	for i = 0, #Challenge.goals - 1 do
		local candidate = (m.challenge - 1 + i) % #Challenge.goals + 1
		local repeats = 0
		for _, id in ipairs(m.participants) do
			if id ~= 0 and previous[id] == candidate then
				repeats += 1
			end
		end
		if repeats < least then
			best, least = candidate, repeats
		end
	end
	m.challenge = best
	for _, id in ipairs(m.participants) do
		if id ~= 0 then
			previous[id] = best
		end
	end
end

function Match.count(match: any): (number, number)
	local active, ready = 0, 0
	for _, id in ipairs(match.participants) do
		if not match.left[id] then
			active += 1
			local slot = match.boards[id]
			if slot and slot.ready then
				ready += 1
			end
		end
	end
	return active, ready
end

function Match.leave(match: any, id: number)
	if match.left[id] or not match.regions[id] then
		return
	end
	match.left[id] = true
	match.missing = true
	match.boards[id] = nil
	local n = Match.count(match)
	if n == 0 or match.state == "Preparing" then
		match.state = "Closed"
	end
end

-- Prefer a theme from the pool that nobody in the group has drawn recently.
function Match.topic(
	ids: { number },
	recent: { [number]: { number } },
	pool: { number },
	random: (number) -> number
): number
	local fresh = {}
	for _, topic in ipairs(pool) do
		local seen = false
		for _, id in ipairs(ids) do
			local list = recent[id]
			if list and table.find(list, topic) then
				seen = true
				break
			end
		end
		if not seen then
			table.insert(fresh, topic)
		end
	end
	local picked = if #fresh > 0 then fresh[random(#fresh)] else pool[random(#pool)]
	for _, id in ipairs(ids) do
		local list = recent[id] or {}
		recent[id] = list
		if #list >= Config.RecentTopics then
			table.remove(list, 1)
		end
		table.insert(list, picked)
	end
	return picked
end

-- Bots sit on seat 0, the same id as an empty seat. They hold no board, so only real players are counted.
-- One person with bots is practice (`bots`). Two or more people keep the rules of a round between people,
-- and `filled` lists the seats that bots took.
function Match.withBots(
	people: { number },
	mode: number,
	key: string,
	topic: number,
	now: number,
	random: (number) -> number
): any
	local ids = table.clone(people)
	for _ = #people + 1, mode do
		table.insert(ids, 0)
	end
	local match = Match.new(ids, key, topic, now, random)
	if #people == 1 then
		match.bots = true
	else
		match.filled = {}
		for slot, id in ipairs(match.participants) do
			if id == 0 then
				table.insert(match.filled, slot)
			end
		end
	end
	match.left[0] = true
	return match
end

-- Called by the server clock. A completed round still uses its full drawing window for edits.
function Match.advance(match: any, now: number): boolean
	if now < match.deadline then
		return false
	end
	if match.state == "Preparing" then
		match.state = "Drawing"
		match.deadline = now + TopicRules.seconds(match.topicId)
	elseif match.state == "Drawing" then
		match.state = "Finalizing"
		match.deadline = now + Config.Finalizing
	elseif match.state == "Finalizing" then
		match.state = "Reveal"
		match.deadline = now + Config.Reveal
	elseif match.state == "Reveal" then
		match.state = "Closed"
	else
		return false
	end
	return true
end

function Match.canDraw(match: any, id: number, now: number): boolean
	return match.state == "Drawing" and match.regions[id] ~= nil and not match.left[id] and now < match.deadline
end

-- Wire allowlist. The board table, other participants' metadata and stroke log are never sent here.
function Match.view(match: any, id: number): any
	assert(match.regions[id] and not match.left[id])
	local slot = match.boards[id]
	local active, ready = Match.count(match)
	return {
		id = match.id,
		state = match.state,
		mode = match.mode,
		topicId = match.topicId,
		challenge = match.challenge,
		region = match.regions[id],
		deadline = match.deadline,
		missing = match.missing,
		bots = match.bots == true,
		filled = match.filled,
		remaining = active,
		readyCount = ready,
		ready = slot.ready,
		rights = slot.rights,
	}
end

return table.freeze(Match)
