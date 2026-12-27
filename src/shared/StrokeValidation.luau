--!strict
local Validate = {}

function Validate.integer(value: any, low: number, high: number): boolean
	return type(value) == "number" and value >= low and value <= high and value % 1 == 0
end

-- Reject sparse arrays and mixed keys without scanning an unbounded payload.
local function arrayLength(a: any, max: number): number
	if type(a) ~= "table" then
		return -1
	end
	local count, biggest = 0, 0
	for k in pairs(a) do
		count += 1
		if count > max or not Validate.integer(k, 1, max) then
			return -1
		end
		biggest = math.max(biggest, k)
	end
	if count ~= biggest then
		return -1
	end
	return count
end

local fields: { [string]: { [string]: boolean } } = {
	start = { kind = true, color = true, size = true, tool = true, points = true },
	drag = { kind = true, points = true },
	finish = { kind = true },
	fill = { kind = true, color = true, points = true },
	undo = { kind = true },
	redo = { kind = true },
	clear = { kind = true },
}

-- The server validates the full batch before applying even its first command.
function Validate.batch(board: any, rights: any, commands: any): (boolean, string, number)
	local n = arrayLength(commands, 12)
	if n < 1 then
		return false, "batch", 0
	end
	local unit = if rights.fine then 1 else 2
	local active = board.brush ~= nil
	local size = if active then board.brush.size else 0
	local last = if active then board.brush.last else 0
	local total, work, fills = 0, 0, 0
	for _, cmd in ipairs(commands) do
		if type(cmd) ~= "table" or type(cmd.kind) ~= "string" or #cmd.kind > 6 then
			return false, "command", 0
		end
		local kind = cmd.kind
		local keys = fields[kind]
		if not keys then
			return false, "kind", 0
		end
		for k in pairs(cmd) do
			if not keys[k] then
				return false, "field", 0
			end
		end
		if active ~= (kind == "drag" or kind == "finish") then
			return false, "order", 0
		end
		if keys.color and not Validate.integer(cmd.color, 1, if rights.paint then 36 else 24) then
			return false, "palette", 0
		end
		if kind == "start" then
			size = cmd.size
			if not (size == 2 or size == 4 or size == 8 or (size == 1 and rights.fine)) then
				return false, "size", 0
			end
			if cmd.tool ~= "pen" and cmd.tool ~= "eraser" and not (cmd.tool == "diamond" and rights.paint) then
				return false, "tool", 0
			end
			active = true
		elseif kind == "finish" then
			active = false
		elseif kind == "fill" then
			fills += 1
			if fills > 2 then
				return false, "fills", 0
			end
			work += 8192
		elseif kind == "clear" then
			work += 8192
		else
			if kind ~= "drag" then
				work += 512
			end
		end
		if keys.points then
			local count = arrayLength(cmd.points, if kind == "fill" then 1 else 48)
			total += count
			if count < 1 or total > 96 then
				return false, "points", 0
			end
			for i, p in ipairs(cmd.points) do
				if not Validate.integer(p, 0, board.height * 64 - 1) then
					return false, "region", 0
				end
				local x, y = p % 64, math.floor(p / 64)
				if x % unit ~= 0 or y % unit ~= 0 then
					return false, "precision", 0
				end
				if active then
					if kind == "start" and i == 1 then
						last = p
					end
					local distance = math.max(math.abs(last % 64 - x), math.abs(math.floor(last / 64) - y))
					work += (1 + distance / unit) * size * size
					last = p
				end
			end
		end
		if work > 48000 then
			return false, "work", 0
		end
	end
	return true, "", work
end

return table.freeze(Validate)
