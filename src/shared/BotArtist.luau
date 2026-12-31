--!strict
local Quick = if script then require(script.Parent.QuickTopics) else require("./QuickTopics")
-- A bot that draws like a hurried person: shaky outlines, colour outside the lines, forgotten details.
-- Its 2x2 indexed sketch never reads a player's board. Artist.tile expands it for the round.
local Math = if script then require(script.Parent.CanvasMath) else require("./CanvasMath")
local Ink = if script then require(script.Parent.Ink) else require("./Ink")
local Sketches = if script then require(script.Parent.BotSketches) else require("./BotSketches")

local Stories = if script then require(script.Parent.StorySketches) else require("./StorySketches")
local Pairs = if script then require(script.Parent.ScenePairs) else require("./ScenePairs")
local Artist = {}
type Path = { { x: number, y: number } }
type Shape = { kind: string, color: number, path: Path, closed: boolean }

Artist.names = table.freeze({ "연필봇", "크레용봇", "물감봇" })
-- Believable wrong picks, such as reaching for red instead of coral.
local confused: { [number]: number } = {
	[1] = 6,
	[5] = 4,
	[8] = 9,
	[9] = 24,
	[10] = 11,
	[11] = 10,
	[14] = 15,
	[15] = 21,
	[16] = 15,
	[17] = 16,
	[18] = 10,
	[20] = 21,
	[21] = 20,
	[23] = 24,
	[24] = 9,
}

local function parse(source: string): { Shape }
	local shapes: { Shape } = {}
	for _, chunk in ipairs(string.split(source, ";")) do
		local words = string.split(chunk, " ")
		local kind = string.lower(words[1])
		local n: { number } = {}
		for i = 2, #words do
			table.insert(n, assert(tonumber(words[i])))
		end
		local path: Path = {}
		if kind == "o" or kind == "d" then
			for i = 0, 27 do
				local a = i * math.pi / 14
				table.insert(path, { x = n[2] + math.cos(a) * n[4], y = n[3] + math.sin(a) * n[5] })
			end
		else
			for i = 2, #n, 2 do
				table.insert(path, { x = n[i], y = n[i + 1] })
			end
		end
		table.insert(shapes, { kind = kind, color = n[1], path = path, closed = kind ~= "l" })
		if kind ~= words[1] then
			local flipped: Path = {}
			for _, p in ipairs(path) do
				table.insert(flipped, { x = 128 - p.x, y = p.y })
			end
			table.insert(shapes, { kind = kind, color = n[1], path = flipped, closed = kind ~= "l" })
		end
	end
	return shapes
end

local function sketch(topic: number, mode: number, slot: number, random: () -> number): buffer
	local item = Quick.items[topic - Quick.first + 1]
	local source = if item then Sketches[item.base] .. ";" .. item.ink else Sketches[topic] or Sketches[1]
	local pose = string.sub(source, 1, 1) == "!"
	local region = Math.region(mode, slot, true)
	local pixels = buffer.create(region.w * region.h)
	buffer.fill(pixels, 0, 1)
	local function around(amount: number): number
		return (random() * 2 - 1) * amount
	end
	local function plot(x: number, y: number, size: number, color: number)
		local left = math.floor((x - size / 2) / 2 + 0.5) * 2 - region.x
		local top = math.floor((y - size / 2) / 2 + 0.5) * 2 - region.y
		for py = math.max(0, top), math.min(region.h, top + size) - 1 do
			for px = math.max(0, left), math.min(region.w, left + size) - 1 do
				buffer.writeu8(pixels, py * region.w + px, color)
			end
		end
	end
	local function segment(x: number, y: number, tx: number, ty: number, size: number, color: number)
		local steps = math.max(1, math.ceil(math.max(math.abs(tx - x), math.abs(ty - y))))
		for i = 0, steps do
			plot(x + (tx - x) * i / steps, y + (ty - y) * i / steps, size, color)
		end
	end

	-- One misjudged placement per bot. Neighbours therefore almost, but not quite, line up.
	local scale, dx, dy = 1 + around(0.07), around(3), around(3)
	local nib = if random() < 0.35 then 4 else 2
	local shake = 1.1 + random() * 1.1
	if pose then
		scale, dx, dy, shake, nib = 1, 0, 0, 0.32, 2
	end

	-- Split long edges and push the points with slow waves, like an unsteady hand.
	local function unsteady(shape: Shape): Path
		local result: Path = {}
		local ox, oy = around(1.4), around(1.4)
		if pose then
			ox, oy = 0, 0
		end
		local a, b, c, d = random() * 6.3, random() * 6.3, random() * 6.3, random() * 6.3
		local travelled = 0
		local count = #shape.path
		for i = 1, if shape.closed then count else count - 1 do
			local from, to = shape.path[i], shape.path[i % count + 1]
			local length = math.sqrt((to.x - from.x) ^ 2 + (to.y - from.y) ^ 2)
			local parts = math.max(1, math.floor(length / 5))
			for part = 0, parts - 1 do
				local t = part / parts
				local s = travelled + length * t
				local x = from.x + (to.x - from.x) * t + math.sin(s * 0.17 + a) * shake + math.sin(s * 0.41 + b) * 0.8
				local y = from.y + (to.y - from.y) * t + math.sin(s * 0.19 + c) * shake + math.sin(s * 0.37 + d) * 0.8
				table.insert(result, { x = 64 + (x - 64) * scale + dx + ox, y = 64 + (y - 64) * scale + dy + oy })
			end
			travelled += length
		end
		if not shape.closed then
			local last = shape.path[count]
			table.insert(result, { x = 64 + (last.x - 64) * scale + dx + ox, y = 64 + (last.y - 64) * scale + dy + oy })
		end
		return result
	end

	local function paint(path: Path, color: number, patchy: boolean)
		local ox, oy = around(1.5), around(1.5)
		local lean = random() * 8
		for y = region.y, region.y + region.h - 1, 2 do
			local hits: { number } = {}
			local cy = y + 1 - oy
			for i, from in ipairs(path) do
				local to = path[i % #path + 1]
				if (from.y <= cy) ~= (to.y <= cy) then
					table.insert(hits, from.x + (cy - from.y) / (to.y - from.y) * (to.x - from.x) + ox)
				end
			end
			table.sort(hits)
			for i = 1, #hits - 1, 2 do
				local first = math.max(region.x, math.floor(hits[i] / 2 + 0.5) * 2)
				local final = math.min(region.x + region.w, hits[i + 1])
				for x = first, final - 1, 2 do
					-- A rushed scribble leaves diagonal stripes of bare paper.
					if not patchy or (x + y + lean) % 10 < 6 then
						plot(x + 1, y + 1, 2, color)
					end
				end
			end
		end
	end

	local shapes = parse(if pose then string.sub(source, 2) else source)
	for index, shape in ipairs(shapes) do
		local detail = not pose and index > 2
		if not (detail and random() < 0.07) then
			local path = unsteady(shape)
			local color = shape.color
			if random() < 0.12 then
				color = confused[color] or color
			end
			if shape.kind == "l" then
				for i = 2, #path do
					segment(path[i - 1].x, path[i - 1].y, path[i].x, path[i].y, math.max(2, nib), color)
				end
			else
				local outlined = shape.kind == "o" or shape.kind == "p"
				if not outlined or random() > 0.05 then
					paint(path, color, outlined and random() < 0.22)
				end
				if outlined then
					-- Sometimes the pen lifts before the loop is closed.
					local stop = if not pose and random() < 0.3 then math.floor(#path * 0.93) else #path
					for i = 1, stop do
						local from, to = path[i], path[i % #path + 1]
						segment(from.x, from.y, to.x, to.y, nib, 2)
					end
				end
			end
		end
	end
	return pixels
end

-- A player owns one character in pairs, or its upper/lower half in squads.
local function sceneSheet(topic: number, mode: number, slot: number, random: () -> number): buffer
	if topic <= Stories.last then
		return Stories.draw(topic, mode, slot, random)
	end
	local pair = Pairs[topic - Stories.last]
	local id = if slot % 2 == 1 then pair.left else pair.right
	local out = buffer.create(128 * 128)
	buffer.fill(out, 0, 1)
	local scale = if mode == 4 then 2 else 1
	local first = if slot >= 3 then 64 else 0
	for side = 1, 2 do
		local half = sketch(id, 2, side, random)
		for y = 0, 127 do
			local row = first + math.floor(y / scale)
			if row >= 6 and row < 122 then
				buffer.copy(out, y * 128 + (side - 1) * 64, half, math.floor((row - 6) * 128 / 116) * 64, 64)
			end
		end
	end
	return out
end

function Artist.draw(topic: number, mode: number, slot: number, random: () -> number): buffer
	if topic >= Stories.first and topic < Quick.first then
		local sheet = sceneSheet(topic, mode, slot, random)
		local h = if mode == 2 then 128 else 64
		local thumbnail = buffer.create(64 * h)
		for y = 0, h - 1, 2 do
			for x = 0, 63, 2 do
				local c = buffer.readu8(sheet, (y * 128 / h + 1) * 128 + x * 2 + 1)
				buffer.fill(thumbnail, y * 64 + x, c, 2)
				buffer.fill(thumbnail, (y + 1) * 64 + x, c, 2)
			end
		end
		return thumbnail
	end
	return sketch(topic, mode, slot, random)
end

-- The plaza still uses the original indexed sketches. In a live game, enlarge
-- each piece to a square, keeping the inner edge aligned with its neighbour.
function Artist.tile(topic: number, mode: number, slot: number, random: () -> number): buffer
	if topic >= Stories.first and topic < Quick.first then
		local sheet = sceneSheet(topic, mode, slot, random)
		local rgba = buffer.create(128 * 128 * 4)
		for i = 0, 128 * 128 - 1 do
			buffer.writeu32(rgba, i * 4, Ink.opaque + Ink.palette[buffer.readu8(sheet, i)])
		end
		return rgba
	end
	local source = Artist.draw(topic, mode, slot, random)
	local tile = buffer.create(128 * 128 * 4)
	buffer.fill(tile, 0, 255)
	local width = if mode == 2 then 96 else 128
	local start = if slot % 2 == 1 then 128 - width else 0
	for y = 0, 127 do
		local row = if mode == 2 then y else math.floor(y / 2)
		for x = 0, width - 1 do
			local color = buffer.readu8(source, row * 64 + math.floor(x * 64 / width))
			buffer.writeu32(tile, (y * 128 + start + x) * 4, Ink.opaque + Ink.palette[color])
		end
	end
	return tile
end

-- Each side commits to a different nib and alignment. Nothing here reads the other half.
function Artist.quizTile(topic: number, slot: number, random: () -> number): buffer
	if topic >= Stories.first and topic < Quick.first then
		return Artist.tile(topic, 2, slot, random)
	end
	local function careful(): number
		return 0.18 + random() * 0.68
	end
	local source = Artist.tile(topic, 2, slot, careful)
	local tile = buffer.create(128 * 128 * 4)
	buffer.fill(tile, 0, 255)
	local offset = if topic == 123 then 0 else (if slot == 1 then -3 else 3)
	for y = 0, 127 do
		local sourceY = y - offset
		if sourceY < 0 or sourceY >= 128 then
			continue
		end
		for x = 0, 127 do
			local pixel = buffer.readu32(source, (sourceY * 128 + x) * 4)
			if slot == 2 and pixel == Ink.opaque + Ink.palette[2] then
				pixel = Ink.opaque + Ink.palette[19]
			end
			buffer.writeu32(tile, (y * 128 + x) * 4, pixel)
		end
	end
	return tile
end

return table.freeze(Artist)
