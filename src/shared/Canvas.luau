--!strict
local Math = if script then require(script.Parent.CanvasMath) else require("./CanvasMath")
local Canvas = {}

export type Brush = { color: number, size: number, unit: number, tool: string, last: number }
export type Board = {
	pixels: buffer,
	height: number,
	brush: Brush?,
	before: buffer?,
	undo: { buffer },
	redo: { buffer },
}

local function copy(data: buffer): buffer
	local output = buffer.create(buffer.len(data))
	buffer.copy(output, 0, data)
	return output
end

function Canvas.new(h: number): Board
	assert(h == 64 or h == 128)
	local pixels = buffer.create(64 * h)
	buffer.fill(pixels, 0, 1)
	return { pixels = pixels, height = h, brush = nil, before = nil, undo = {}, redo = {} }
end

-- History stores immutable buffers. Only the current sheet is mutable.
function Canvas.clone(board: Board): Board
	return {
		pixels = copy(board.pixels),
		height = board.height,
		brush = if board.brush then table.clone(board.brush) else nil,
		before = board.before,
		undo = table.clone(board.undo),
		redo = table.clone(board.redo),
	}
end

local function remember(board: Board)
	if not board.before then
		board.before = copy(board.pixels)
	end
end

local function write(board: Board, offset: number, color: number)
	if buffer.readu8(board.pixels, offset) ~= color then
		remember(board)
		buffer.writeu8(board.pixels, offset, color)
	end
end

local function finish(board: Board)
	local old = board.before
	if old then
		if #board.undo == 30 then
			table.remove(board.undo, 1)
		end
		table.insert(board.undo, old)
		table.clear(board.redo)
	end
	board.before = nil
	board.brush = nil
end

local function swap(board: Board, from: { buffer }, to: { buffer })
	local pixels = table.remove(from)
	if pixels then
		table.insert(to, board.pixels)
		board.pixels = copy(pixels)
	end
end

local function stamp(board: Board, brush: Brush, x: number, y: number)
	local size, u = brush.size, brush.unit
	local start = math.floor((size - u) / (2 * u)) * u
	local radius = size / 2
	for j = 0, size - u, u do
		for i = 0, size - u, u do
			local px, py = x - start + i, y - start + j
			local inside = px >= 0 and px < 64 and py >= 0 and py < board.height
			local distance = math.abs(i + u / 2 - radius) + math.abs(j + u / 2 - radius)
			if inside and (brush.tool ~= "diamond" or distance <= radius) then
				for v = 0, u - 1 do
					for t = 0, u - 1 do
						write(board, (py + v) * 64 + px + t, brush.color)
					end
				end
			end
		end
	end
end

-- Use an iterative queue. Mark on enqueue so no coordinate is visited twice.
local function fill(board: Board, seed: number, color: number)
	local original = buffer.readu8(board.pixels, seed)
	if original == color then
		return
	end
	local cap = 64 * board.height
	local list = buffer.create(cap * 2)
	local head, tail = 0, 0
	local function push(offset: number)
		if buffer.readu8(board.pixels, offset) == original then
			write(board, offset, color)
			buffer.writeu16(list, tail, offset)
			tail += 2
		end
	end
	push(seed)
	while head < tail do
		local at = buffer.readu16(list, head)
		head += 2
		if at % 64 ~= 0 then
			push(at - 1)
		end
		if at % 64 ~= 63 then
			push(at + 1)
		end
		if at >= 64 then
			push(at - 64)
		end
		if at < cap - 64 then
			push(at + 64)
		end
	end
	finish(board)
end

-- Receives validated commands only. A long drag spanning many packets is one undo step.
function Canvas.apply(board: Board, command: any, unit: number)
	local kind = command.kind
	if kind == "undo" then
		swap(board, board.undo, board.redo)
	elseif kind == "redo" then
		swap(board, board.redo, board.undo)
	elseif kind == "finish" then
		finish(board)
	elseif kind == "fill" then
		fill(board, command.points[1], command.color)
	elseif kind == "clear" then
		for offset = 0, 64 * board.height - 1 do
			write(board, offset, 1)
		end
		finish(board)
	else
		if kind == "start" then
			board.brush = {
				color = if command.tool == "eraser" then 1 else command.color,
				tool = command.tool,
				size = command.size,
				unit = unit,
				last = command.points[1],
			}
		end
		local brush = assert(board.brush)
		local function draw(x: number, y: number)
			stamp(board, brush, x, y)
		end
		for _, point in ipairs(command.points) do
			Math.line(brush.last, point, brush.unit, draw)
			brush.last = point
		end
	end
end

return table.freeze(Canvas)
