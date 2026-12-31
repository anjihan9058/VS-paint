--!strict
-- One bot, one 128-square sheet. World coordinates span 256 x 128. Even a line
-- crossing the fold is rasterized twice, with a different hand on either side.
local Brush = {}
function Brush.new(mode: number, slot: number, random: () -> number)
	local out = buffer.create(128 * 128)
	buffer.fill(out, 0, 1)
	local right = slot % 2 == 0
	local lower = slot >= 3
	local shiftX = if right then 128 else 0
	local shiftY = if lower then 128 else 0
	local function vary(amount: number): number
		return (random() * 2 - 1) * amount
	end
	local weight = if right ~= lower then 2 else 3
	local wobble = if weight == 2 then 0.58 else 0.94
	local roll = vary(0.052)
	local dy = vary(2) + (if right then 1.8 else -1.8)
	local sx = 1 + vary(0.025)
	local sy = (if mode == 2 then 1 else 1.72) * (1 + vary(0.025))
	local color = if right ~= lower then 19 else 2
	local function plot(x: number, y: number, c: number, n: number)
		local px = math.floor(x - (n - 1) / 2 + 0.5)
		local py = math.floor(y - (n - 1) / 2 + 0.5)
		for row = math.max(0, py), math.min(127, py + n - 1) do
			local start, stop = math.max(0, px), math.min(127, px + n - 1)
			if start <= stop then
				buffer.fill(out, row * 128 + start, c, stop - start + 1)
			end
		end
	end
	local function paint(fill: number?, edge: number?, points: { number }, n: number)
		local minX, maxX = 300, -50
		local minY, maxY = 200, -50
		for i = 1, #points, 2 do
			minX = math.min(minX, points[i])
			maxX = math.max(maxX, points[i])
			minY = math.min(minY, points[i + 1])
			maxY = math.max(maxY, points[i + 1])
		end
		if
			maxX < shiftX - 9
			or minX > shiftX + 137
			or (mode == 4 and ((lower and maxY < 55) or (not lower and minY > 73)))
		then
			return
		end
		local xy = {}
		local top, bottom = 200, -200
		local function add(x: number, y: number)
			local px = x - 128
			local py = y - 64
			local tx = px * sx + 128 - shiftX + py * roll + vary(wobble)
			local ty = py * sy + 64 * mode / 2 - shiftY - (x - shiftX - 64) * roll + dy + vary(wobble)
			table.insert(xy, tx)
			table.insert(xy, ty)
			top = math.min(top, ty)
			bottom = math.max(bottom, ty)
		end
		for i = 1, #points, 2 do
			local x, y = points[i], points[i + 1]
			add(x, y)
			if i < #points - 1 or fill then
				local j = (i + 1) % #points + 1
				local dx, dy2 = points[j] - x, points[j + 1] - y
				local sections = math.ceil(math.max(math.abs(dx), math.abs(dy2)) / 9)
				for k = 1, sections - 1 do
					add(x + dx * k / sections, y + dy2 * k / sections)
				end
			end
		end
		if fill then
			local hits = {}
			for y = math.max(0, math.floor(top)), math.min(127, math.ceil(bottom)) do
				table.clear(hits)
				for i = 1, #xy, 2 do
					local j = (i + 1) % #xy + 1
					local v1, v2 = xy[i + 1], xy[j + 1]
					if (v1 > y) ~= (v2 > y) then
						table.insert(hits, xy[i] + (xy[j] - xy[i]) * (y - v1) / (v2 - v1))
					end
				end
				table.sort(hits)
				for k = 1, #hits - 1, 2 do
					local x0 = math.max(0, math.floor(hits[k] + 0.5))
					local x1 = math.min(127, math.floor(hits[k + 1] + 0.5))
					if x0 <= x1 then
						buffer.fill(out, y * 128 + x0, fill, x1 - x0 + 1)
					end
				end
			end
		end
		if edge then
			for i = 1, #xy - (if fill then 0 else 2), 2 do
				local j = (i + 1) % #xy + 1
				local dx, dy2 = xy[j] - xy[i], xy[j + 1] - xy[i + 1]
				local steps = math.max(1, math.ceil(math.max(math.abs(dx), math.abs(dy2))))
				for k = 0, steps do
					plot(xy[i] + dx * k / steps, xy[i + 1] + dy2 * k / steps, edge, n)
				end
			end
		end
	end
	local function ellipse(c: number, x: number, y: number, a: number, b: number, edge: number?)
		local points = {}
		local count = if a + b > 25 then 26 else 14
		for i = 1, count do
			local angle = i * math.pi * 2 / count
			table.insert(points, x + a * math.cos(angle))
			table.insert(points, y + b * math.sin(angle))
		end
		paint(c, edge, points, weight)
	end
	local function oval(c: number, x: number, y: number, a: number, b: number)
		ellipse(c, x, y, a, b, color)
	end
	local function dot(c: number, x: number, y: number, a: number, b: number)
		ellipse(c, x, y, a, b, nil)
	end
	local function polygon(c: number, ...: number)
		paint(c, color, { ... }, weight)
	end
	local function box(c: number, x: number, y: number, w: number, h: number)
		polygon(c, x, y, x + w, y, x + w, y + h, x, y + h)
	end
	local function line(c: number, ...: number)
		paint(nil, if c == 2 then color else c, { ... }, weight)
	end
	return out, oval, dot, polygon, box, line
end
return table.freeze(Brush)
