--!strict
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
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

-- Called by the server clock. A completed round still uses its full drawing window for edits.
function Match.advance(match: any, now: number): boolean
	if now < match.deadline then
		return false
	end
	if match.state == "Preparing" then
		match.state = "Drawing"
		match.deadline = now + Config.Draw[match.mode]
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
		region = match.regions[id],
		deadline = match.deadline,
		missing = match.missing,
		remaining = active,
		readyCount = ready,
		ready = slot.ready,
		rights = slot.rights,
	}
end

return table.freeze(Match)
