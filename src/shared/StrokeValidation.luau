--!strict
local Ink = if script then require(script.Parent.Ink) else require("./Ink")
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
	start = { kind = true, color = true, size = true, tool = true, points = true, alpha = true },
	shape = { kind = true, color = true, size = true, tool = true, points = true, alpha = true },
	layer = { kind = true, op = true, index = true },
	drag = { kind = true, points = true },
	finish = { kind = true },
	fill = { kind = true, color = true, points = true, alpha = true },
	undo = { kind = true },
	redo = { kind = true },
	clear = { kind = true },
}

local tips = { pen = true, eraser = true, marker = true, diamond = true }
local shapes = { line = true, box = true, ellipse = true, star = true }
local layerOps = { add = true, copy = true, remove = true, select = true, toggle = true, up = true, down = true }

-- The server validates the full batch before applying even its first command.
function Validate.batch(board: any, _rights: any, commands: any): (boolean, string, number)
	local n = arrayLength(commands, 12)
	if n < 1 then
		return false, "batch", 0
	end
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
		if keys.color and not Validate.integer(cmd.color, 0, Ink.white) then
			return false, "color", 0
		end
		if cmd.alpha ~= nil and not Validate.integer(cmd.alpha, 1, 255) then
			return false, "alpha", 0
		end
		if kind == "start" or kind == "shape" then
			size = cmd.size
			if not Validate.integer(size, 1, Ink.maxSize) then
				return false, "size", 0
			end
			local allowed: { [string]: boolean } = if kind == "shape" then shapes else tips
			if type(cmd.tool) ~= "string" or not allowed[cmd.tool] then
				return false, "tool", 0
			end
			active = kind == "start"
			if kind == "shape" then
				work += 1024 * size * size
			end
		elseif kind == "finish" then
			active = false
		elseif kind == "fill" then
			fills += 1
			if fills > 2 then
				return false, "fills", 0
			end
			work += 100000
		elseif kind == "layer" then
			if
				type(cmd.op) ~= "string"
				or not layerOps[cmd.op]
				or not Validate.integer(cmd.index, 1, Ink.maxLayers)
			then
				return false, "layer", 0
			end
			work += if cmd.op == "select" then 512 else 60000
		elseif kind ~= "drag" then
			work += 60000
		end
		if keys.points then
			local count = arrayLength(cmd.points, if kind == "fill" then 1 else 48)
			total += count
			if count < 1 or total > 96 or (kind == "shape" and count ~= 2) then
				return false, "points", 0
			end
			for i, p in ipairs(cmd.points) do
				if not Validate.integer(p, 0, 128 * 128 - 1) then
					return false, "region", 0
				end
				local x, y = p % 128, math.floor(p / 128)
				if active then
					if kind == "start" and i == 1 then
						last = p
					end
					local distance = math.max(math.abs(last % 128 - x), math.abs(math.floor(last / 128) - y))
					work += (1 + distance) * size * size
					last = p
				end
			end
		end
		if work > 600000 then
			return false, "work", 0
		end
	end
	return true, "", work
end

return table.freeze(Validate)
