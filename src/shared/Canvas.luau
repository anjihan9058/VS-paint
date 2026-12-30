--!strict
local Math = if script then require(script.Parent.CanvasMath) else require("./CanvasMath")
local Ink = if script then require(script.Parent.Ink) else require("./Ink")
local Canvas = {}
local count, bytes = 128 * 128, 128 * 128 * 4

type Layer = { pixels: buffer, visible: boolean, solid: number? }
type State = { layers: { Layer }, active: number }
type Brush = { last: number, tool: string, size: number, color: number, alpha: number, touched: buffer }
export type Board = {
	pixels: buffer,
	layers: { Layer },
	active: number,
	before: State?,
	brush: Brush?,
	undo: { State },
	redo: { State },
}

local function copy(source: buffer): buffer
	local result = buffer.create(buffer.len(source))
	buffer.copy(result, 0, source)
	return result
end

function Canvas.new(): Board
	local pixels = buffer.create(bytes)
	buffer.fill(pixels, 0, 255)
	return {
		pixels = pixels,
		layers = { { pixels = buffer.create(bytes), visible = true, solid = 0 } },
		active = 1,
		brush = nil,
		before = nil,
		undo = {},
		redo = {},
	}
end

-- Layer buffers become immutable when captured. Only the painted layer is
-- copied on the next edit. Undo/redo does not copy the entire stack.
local function snapshot(board: Board): State
	return { layers = table.clone(board.layers), active = board.active }
end

function Canvas.clone(board: Board): Board
	local result = table.clone(board)
	result.pixels = copy(board.pixels)
	result.layers = table.clone(board.layers)
	local brush = board.brush
	if brush then
		local layer = board.layers[board.active]
		result.layers[board.active] = { pixels = copy(layer.pixels), visible = layer.visible, solid = layer.solid }
		local nextBrush = table.clone(brush)
		nextBrush.touched = copy(brush.touched)
		result.brush = nextBrush
	end
	result.undo = table.clone(board.undo)
	result.redo = table.clone(board.redo)
	return result
end

local function flatten(board: Board, offset: number)
	local pixel = 0xFFFFFFFF
	for _, layer in ipairs(board.layers) do
		if layer.visible then
			pixel = Ink.over(pixel, buffer.readu32(layer.pixels, offset))
		end
	end
	buffer.writeu32(board.pixels, offset, pixel)
end

local function solidBuffer(data: buffer, color: number)
	buffer.writeu32(data, 0, color)
	local length = 4
	while length < bytes do
		buffer.copy(data, length, data, 0, length)
		length *= 2
	end
end

local function refresh(board: Board)
	-- Skip empty layers. A solid, opaque top layer covers everything below it.
	local top = 0
	for i = #board.layers, 1, -1 do
		local layer = board.layers[i]
		if layer.visible and layer.solid ~= 0 then
			top = i
			break
		end
	end
	if top == 0 then
		buffer.fill(board.pixels, 0, 255)
		return
	end
	local layer = board.layers[top]
	local solid = layer.solid
	if solid and (solid >= Ink.opaque or top == 1) then
		solidBuffer(board.pixels, Ink.over(0xFFFFFFFF, solid))
	elseif top == 1 then
		for at = 0, bytes - 4, 4 do
			local rgba = buffer.readu32(layer.pixels, at)
			buffer.writeu32(
				board.pixels,
				at,
				if rgba == 0 then 0xFFFFFFFF elseif rgba >= Ink.opaque then rgba else Ink.over(0xFFFFFFFF, rgba)
			)
		end
	else
		for i = 0, bytes - 4, 4 do
			flatten(board, i)
		end
	end
end

local function write(board: Board, offset: number, value: number)
	local layer = board.layers[board.active]
	if not layer.visible or buffer.readu32(layer.pixels, offset) == value then
		return
	end
	if not board.before then
		board.before = snapshot(board)
		layer = { pixels = copy(layer.pixels), visible = true }
		board.layers[board.active] = layer
	end
	buffer.writeu32(layer.pixels, offset, value)
	if board.active == #board.layers and value >= Ink.opaque then
		buffer.writeu32(board.pixels, offset, value)
	else
		flatten(board, offset)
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

local function swap(board: Board, from: { State }, to: { State })
	local state = table.remove(from)
	if state then
		table.insert(to, snapshot(board))
		board.layers = table.clone(state.layers)
		board.active = state.active
		refresh(board)
	end
end

local function editLayer(board: Board, op: string, index: number)
	local layers = board.layers
	local layer = layers[index]
	if not layer then
		return
	end
	if op == "select" then
		board.active = index
		return
	end
	local old = snapshot(board)
	if (op == "add" or op == "copy") and #layers < Ink.maxLayers then
		table.insert(layers, index + 1, {
			pixels = if op == "copy" then layer.pixels else buffer.create(bytes),
			visible = true,
			solid = if op == "copy" then layer.solid else 0,
		})
		board.active = index + 1
	elseif op == "remove" and #layers > 1 then
		table.remove(layers, index)
		board.active = math.min(index, #layers)
	elseif op == "toggle" then
		layers[index] = { pixels = layer.pixels, visible = not layer.visible, solid = layer.solid }
	elseif (op == "up" and index < #layers) or (op == "down" and index > 1) then
		local dest = if op == "up" then index + 1 else index - 1
		layers[dest], layers[index] = layer, layers[dest]
		board.active = dest
	else
		return
	end
	board.before = old
	if op ~= "add" then
		refresh(board)
	end
	finish(board)
end

-- Round, square and diamond tips. A translucent stroke blends only once per
-- pixel, even when its path crosses itself or spans multiple network batches.
local function stamp(board: Board, brush: Brush, x: number, y: number)
	local size = brush.size
	local offset = math.floor((size - 1) / 2)
	local radius = size / 2
	local color = brush.color + brush.alpha * 0x1000000
	local data = board.layers[board.active].pixels
	for j = math.max(0, offset - y), math.min(size - 1, 127 + offset - y) do
		local dy = math.abs(j + 0.5 - radius)
		local reach = if brush.tool == "marker"
			then radius
			elseif brush.tool == "diamond" then math.max(0.5, radius - dy)
			else math.sqrt(radius * radius - dy * dy)
		local first = math.max(0, x - offset + math.ceil(radius - 0.5 - reach))
		local last = math.min(127, x - offset + math.floor(radius - 0.5 + reach))
		local row = (y - offset + j) * 128
		for col = first, last do
			local index = row + col
			if buffer.readu8(brush.touched, index) == 0 then
				buffer.writeu8(brush.touched, index, 1)
				local at = index * 4
				local old = buffer.readu32(data, at)
				local value = if brush.tool == "eraser" then 0 else Ink.over(old, color)
				write(board, at, value)
			end
		end
	end
end

-- Four-connected flood fill on the active layer. Transparent pixels and
-- deliberate white paint are distinct. Each enqueued coordinate changes once.
local function fill(board: Board, seed: number, color: number)
	local layer = board.layers[board.active]
	local source = buffer.readu32(layer.pixels, seed * 4)
	local target = Ink.over(source, color)
	if not layer.visible or source == target then
		return
	end
	board.before = snapshot(board)
	if layer.solid ~= nil then
		local pixels = buffer.create(bytes)
		solidBuffer(pixels, target)
		board.layers[board.active] = { pixels = pixels, visible = true, solid = target }
		refresh(board)
		finish(board)
		return
	end

	-- Queue whole horizontal spans, marking them at discovery. A row has at
	-- most 64 disjoint spans. Their two endpoints always fit in this buffer.
	local data = copy(layer.pixels)
	board.layers[board.active] = { pixels = data, visible = true }
	local queue = buffer.create(count * 2)
	local head, tail = 0, 0
	local direct = board.active == #board.layers and target >= Ink.opaque
	local function span(seedIndex: number): number
		local first, last = seedIndex, seedIndex
		while first % 128 > 0 and buffer.readu32(data, first * 4 - 4) == source do
			first -= 1
		end
		while last % 128 < 127 and buffer.readu32(data, last * 4 + 4) == source do
			last += 1
		end
		for at = first * 4, last * 4, 4 do
			buffer.writeu32(data, at, target)
			if direct then
				buffer.writeu32(board.pixels, at, target)
			else
				flatten(board, at)
			end
		end
		buffer.writeu16(queue, tail, first)
		buffer.writeu16(queue, tail + 2, last)
		tail += 4
		return last
	end
	local function scan(first: number, last: number)
		local i = first
		while i <= last do
			if buffer.readu32(data, i * 4) == source then
				i = span(i)
			end
			i += 1
		end
	end
	span(seed)
	while head < tail do
		local first, last = buffer.readu16(queue, head), buffer.readu16(queue, head + 2)
		head += 4
		if first >= 128 then
			scan(first - 128, last - 128)
		end
		if last < count - 128 then
			scan(first + 128, last + 128)
		end
	end
	finish(board)
end

local function shape(tool: string, a: number, b: number, draw: (number, number) -> ())
	local x, y = a % 128, math.floor(a / 128)
	local tx, ty = b % 128, math.floor(b / 128)
	if x == tx or y == ty or tool == "line" then
		Math.line(a, b, draw)
	elseif tool == "box" then
		local c, d = y * 128 + tx, ty * 128 + x
		Math.line(a, c, draw)
		Math.line(c, b, draw)
		Math.line(b, d, draw)
		Math.line(d, a, draw)
	else
		local prev = nil
		local steps = if tool == "star"
			then 10
			else math.max(16, math.ceil(math.max(math.abs(tx - x), math.abs(ty - y)) * 1.6))
		for i = 0, steps do
			local angle = i * 2 * math.pi / steps - math.pi / 2
			local r = if tool == "star" and i % 2 == 1 then 0.44 else 1
			local px = math.round((tx + x + r * math.abs(tx - x) * math.cos(angle)) / 2)
			local py = math.round((ty + y + r * math.abs(ty - y) * math.sin(angle)) / 2)
			local nextPoint = py * 128 + px
			if prev then
				Math.line(prev, nextPoint, draw)
			end
			prev = nextPoint
		end
	end
end

function Canvas.apply(board: Board, command: any)
	local kind = command.kind
	if kind == "undo" then
		swap(board, board.undo, board.redo)
	elseif kind == "redo" then
		swap(board, board.redo, board.undo)
	elseif kind == "layer" then
		editLayer(board, command.op, command.index)
	elseif kind == "finish" then
		finish(board)
	elseif kind == "fill" then
		fill(board, command.points[1], command.color + (command.alpha or 255) * 0x1000000)
	elseif kind == "clear" then
		local index = board.active
		if not board.layers[index].visible or board.layers[index].solid == 0 then
			return
		end
		board.before = snapshot(board)
		board.layers[index] = { pixels = buffer.create(bytes), visible = true, solid = 0 }
		refresh(board)
		finish(board)
	else
		if kind == "start" or kind == "shape" then
			board.brush = {
				last = command.points[1],
				tool = command.tool,
				size = command.size,
				color = command.color,
				alpha = command.alpha or 255,
				touched = buffer.create(count),
			}
		end
		local brush = assert(board.brush)
		local function draw(x: number, y: number)
			stamp(board, brush, x, y)
		end
		if kind == "shape" then
			shape(brush.tool, command.points[1], command.points[2], draw)
			finish(board)
		else
			for _, point in ipairs(command.points) do
				Math.line(brush.last, point, draw)
				brush.last = point
			end
		end
	end
end

return table.freeze(Canvas)
