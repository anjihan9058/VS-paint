--!strict
-- One FIFO per mode. A blocked pair cannot starve later compatible groups.
local Queue = {}
type State = {
	lines: { [number]: { number } },
	byId: { [number]: number },
	stamp: { [number]: number },
	due: { [number]: number },
}
type Compatible = (number, number) -> boolean

function Queue.new(): State
	return { lines = { [2] = {}, [4] = {} }, byId = {}, stamp = {}, due = {} }
end

-- After `due`, the round starts with whoever is there. Without it the player waits for a full group.
function Queue.join(q: State, id: number, mode: number, now: number, due: number?): boolean
	if not q.lines[mode] or q.byId[id] then
		return false
	end
	table.insert(q.lines[mode], id)
	q.byId[id] = mode
	q.stamp[id] = now
	q.due[id] = due or math.huge
	return true
end

function Queue.leave(q: State, id: number): boolean
	local mode = q.byId[id]
	if not mode then
		return false
	end
	local line = q.lines[mode]
	local index = table.find(line, id)
	if index then
		table.remove(line, index)
	end
	q.byId[id] = nil
	q.stamp[id] = nil
	q.due[id] = nil
	return true
end

function Queue.take(q: State, mode: number, compatible: Compatible): { number }?
	local line = q.lines[mode]
	local group: { number } = {}
	local function search(at: number): boolean
		if #group == mode then
			return true
		end
		for i = at, #line - (mode - #group) + 1 do
			local id = line[i]
			local ok = true
			for _, other in ipairs(group) do
				if not compatible(id, other) then
					ok = false
					break
				end
			end
			if ok then
				table.insert(group, id)
				if search(i + 1) then
					return true
				end
				table.remove(group)
			end
		end
		return false
	end
	if not search(1) then
		return nil
	end
	for _, id in ipairs(group) do
		Queue.leave(q, id)
	end
	return group
end

-- The first player whose wait is over leaves with every compatible person in line. Bots take the other seats.
function Queue.takeDue(q: State, mode: number, now: number, compatible: Compatible): { number }?
	local line = q.lines[mode]
	local group: { number } = {}
	for _, id in ipairs(line) do
		if now >= q.due[id] then
			group[1] = id
			break
		end
	end
	if #group == 0 then
		return nil
	end
	for _, id in ipairs(line) do
		local ok = #group < mode and id ~= group[1]
		for _, other in ipairs(group) do
			ok = ok and compatible(id, other)
		end
		if ok then
			table.insert(group, id)
		end
	end
	for _, id in ipairs(group) do
		Queue.leave(q, id)
	end
	return group
end

return table.freeze(Queue)
