--!strict
--!native
-- Paints crisp vector shapes into a pixel buffer: outlines, bevels, gradients and glows from distance fields.
-- Pure code, used for title crests and particle pictures. Y points down and (0, 0) is the middle.
local Stencil = {}
local V2 = Vector2.new
local abs, max, min, sqrt, floor = math.abs, math.max, math.min, math.sqrt, math.floor

export type Look = {
	-- Colours from top to bottom, or along `angle` in degrees.
	fill: { string }?,
	angle: number?,
	-- Hard bands instead of a blend.
	bands: boolean?,
	alpha: number?,
	line: string?,
	wide: number?,
	bevel: number?,
	glow: string?,
	reach: number?,
	-- Lighter upper half, like candy.
	gloss: number?,
}
type Field = (number, number) -> number
export type Sheet = { w: number, h: number, scale: number, px: { number }, pause: (() -> ())? }

function Stencil.new(w: number, h: number, scale: number, pause: (() -> ())?): Sheet
	local wide, tall = floor(w * scale), floor(h * scale)
	return { w = wide, h = tall, scale = scale, px = table.create(wide * tall * 4, 0), pause = pause }
end

local function parse(hex: string): { number }
	local c = Color3.fromHex(hex)
	return { c.R, c.G, c.B }
end

local function paint(sheet: Sheet, field: Field, low: Vector2, high: Vector2, look: Look, exact: boolean?)
	local s, px = sheet.scale, sheet.px
	local line = look.wide or 0
	local reach = if look.glow then look.reach or 8 else 0
	local pad = max(line, reach) + 1
	local x0, x1 =
		max(0, floor((low.X - pad) * s + sheet.w / 2)), min(sheet.w - 1, floor((high.X + pad) * s + sheet.w / 2))
	local y0, y1 =
		max(0, floor((low.Y - pad) * s + sheet.h / 2)), min(sheet.h - 1, floor((high.Y + pad) * s + sheet.h / 2))
	local stops = {}
	for i, hex in ipairs(look.fill or {}) do
		stops[i] = parse(hex)
	end
	local edge = if look.line then parse(look.line) else nil
	local halo = if look.glow then parse(look.glow) else nil
	local turn = math.rad(look.angle or 0)
	local dx, dy = math.sin(turn), math.cos(turn)
	local mid = (low + high) / 2
	local half = max(1e-3, (abs(dx) * (high.X - low.X) + abs(dy) * (high.Y - low.Y)) / 2)
	local bevel, strength, gloss = look.bevel or 0, look.alpha or 1, look.gloss or 0
	local function blend(at: number, r: number, g: number, b: number, a: number)
		local under = px[at + 4]
		local out = a + under * (1 - a)
		if out > 0 then
			local keep = under * (1 - a) / out
			local take = a / out
			px[at + 1] = px[at + 1] * keep + r * take
			px[at + 2] = px[at + 2] * keep + g * take
			px[at + 3] = px[at + 3] * keep + b * take
			px[at + 4] = out
		end
	end
	-- True distances let whole tiles be skipped when they lie outside, or filled when they lie deep inside.
	local tile = 8
	local spare = tile * 0.71 / s + 1
	local tiles: { number | false } = {}
	for iy = y0, y1 do
		if (iy - y0) % tile == 0 and exact then
			table.clear(tiles)
			for ix = x0, x1, tile do
				local d = field((ix + tile / 2 - sheet.w / 2) / s, (iy + tile / 2 - sheet.h / 2) / s)
				local plain = d > max(line, reach) + spare or d < -max(bevel, 1.6) - spare
				table.insert(tiles, if plain then d else false)
			end
		end
		if sheet.pause and iy % 6 == 0 then
			sheet.pause()
		end
		local y = (iy + 0.5 - sheet.h / 2) / s
		for ix = x0, x1 do
			local x = (ix + 0.5 - sheet.w / 2) / s
			local d = (exact and tiles[(ix - x0) // tile + 1] or field(x, y)) :: number
			local at = (iy * sheet.w + ix) * 4
			if halo and d > 0 and d < reach then
				local soft = 1 - d / reach
				blend(at, halo[1], halo[2], halo[3], soft * soft * 0.8 * strength)
			end
			if edge and d < line + 1 / s then
				blend(at, edge[1], edge[2], edge[3], min(1, max(0, (line - d) * s + 0.5)) * strength)
			end
			local cover = min(1, max(0, 0.5 - d * s))
			if cover > 0 and #stops > 0 then
				local along = min(1, max(0, (((x - mid.X) * dx + (y - mid.Y) * dy) / half + 1) / 2))
				local r, g, b
				if #stops == 1 then
					r, g, b = stops[1][1], stops[1][2], stops[1][3]
				elseif look.bands then
					local tone = stops[min(#stops, floor(along * #stops) + 1)]
					r, g, b = tone[1], tone[2], tone[3]
				else
					local spot = along * (#stops - 1)
					local k = min(#stops - 2, floor(spot))
					local t = spot - k
					local p, q = stops[k + 1], stops[k + 2]
					r, g, b = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t
				end
				if bevel > 0 and d > -bevel then
					-- Light falls from the upper left onto a rounded rim.
					local slope = (field(x - 0.6, y - 0.8) - d) * (1 + d / bevel)
					if slope > 0 then
						r, g, b = r + (1 - r) * slope * 0.85, g + (1 - g) * slope * 0.85, b + (1 - b) * slope * 0.85
					else
						local dim = 1 + slope * 0.5
						r, g, b = r * dim, g * dim * 0.97, b * dim
					end
				end
				if gloss > 0 and y < mid.Y - half * 0.04 and d < -1.6 then
					local lift = gloss * (0.35 + 0.65 * (mid.Y - y) / half)
					r, g, b = r + (1 - r) * lift, g + (1 - g) * lift, b + (1 - b) * lift
				end
				blend(at, r, g, b, cover * strength)
			end
		end
	end
end

-- A soft cloud of colour without an edge.
function Stencil.haze(sheet: Sheet, x: number, y: number, w: number, h: number, tone: string, alpha: number)
	paint(sheet, function(px, py)
		return ((px - x) / w * 2) ^ 2 + ((py - y) / h * 2) ^ 2
	end, V2(x - w / 2, y - h / 2), V2(x + w / 2, y + h / 2), { glow = tone, reach = 1, alpha = alpha * 1.25 })
end

-- Any closed outline. `round` softens its corners.
function Stencil.poly(sheet: Sheet, points: { Vector2 }, look: Look, round: number?)
	local n, soft = #points, round or 0
	local low, high = points[1], points[1]
	local ax, ay, ex, ey, ll = {}, {}, {}, {}, {}
	for i, p in ipairs(points) do
		local q = points[i % n + 1]
		low, high = low:Min(p), high:Max(p)
		ax[i], ay[i], ex[i], ey[i] = p.X, p.Y, q.X - p.X, q.Y - p.Y
		ll[i] = max(1e-9, ex[i] * ex[i] + ey[i] * ey[i])
	end
	paint(sheet, function(x, y)
		local best, inside = 1e9, false
		for i = 1, n do
			local px, py = x - ax[i], y - ay[i]
			local eX, eY = ex[i], ey[i]
			local t = (px * eX + py * eY) / ll[i]
			t = if t < 0 then 0 elseif t > 1 then 1 else t
			local rx, ry = px - eX * t, py - eY * t
			local d = rx * rx + ry * ry
			if d < best then
				best = d
			end
			if (py < 0) ~= (py - eY < 0) and px < eX * py / eY then
				inside = not inside
			end
		end
		return (if inside then -sqrt(best) else sqrt(best)) - soft
	end, low - V2(soft, soft), high + V2(soft, soft), look, true)
end

function Stencil.box(sheet: Sheet, x: number, y: number, w: number, h: number, r: number, look: Look, skew: number?)
	local lean = skew or 0
	paint(sheet, function(px, py)
		local dx = abs(px - x + (py - y) * lean) - w / 2 + r
		local dy = abs(py - y) - h / 2 + r
		local ox, oy = max(dx, 0), max(dy, 0)
		return sqrt(ox * ox + oy * oy) + min(max(dx, dy), 0) - r
	end, V2(x - w / 2 - abs(lean) * h / 2, y - h / 2), V2(x + w / 2 + abs(lean) * h / 2, y + h / 2), look)
end

function Stencil.oval(sheet: Sheet, x: number, y: number, w: number, h: number, look: Look, tilt: number?)
	local a = math.rad(tilt or 0)
	local ca, sa = math.cos(a), math.sin(a)
	local rx, ry = w / 2, h / 2
	local far = max(rx, ry)
	paint(sheet, function(px, py)
		local dx, dy = px - x, py - y
		local ux, uy = dx * ca + dy * sa, -dx * sa + dy * ca
		local k1 = sqrt((ux / rx) ^ 2 + (uy / ry) ^ 2)
		local k2 = sqrt((ux / (rx * rx)) ^ 2 + (uy / (ry * ry)) ^ 2)
		return if k2 < 1e-9 then -min(rx, ry) else k1 * (k1 - 1) / k2
	end, V2(x - far, y - far), V2(x + far, y + far), look)
end

-- A brush stroke through the points. Its width runs from `first` to `last`.
function Stencil.stroke(sheet: Sheet, points: { Vector2 }, first: number, last: number, look: Look)
	local low, high = points[1], points[1]
	for _, p in ipairs(points) do
		low, high = low:Min(p), high:Max(p)
	end
	local n = #points - 1
	local fat = max(first, last) / 2
	paint(sheet, function(x, y)
		local best = 1e9
		for i = 1, n do
			local p, q = points[i], points[i + 1]
			local eX, eY = q.X - p.X, q.Y - p.Y
			local px, py = x - p.X, y - p.Y
			local t = min(1, max(0, (px * eX + py * eY) / max(1e-9, eX * eX + eY * eY)))
			local rx, ry = px - eX * t, py - eY * t
			local d = sqrt(rx * rx + ry * ry) - (first + (last - first) * ((i - 1 + t) / n)) / 2
			if d < best then
				best = d
			end
		end
		return best
	end, low - V2(fat, fat), high + V2(fat, fat), look, true)
end

function Stencil.star(x: number, y: number, points: number, wide: number, inner: number, tilt: number?): { Vector2 }
	local outline = {}
	for i = 0, points * 2 - 1 do
		local a = i / points * math.pi - math.pi / 2 + math.rad(tilt or 0)
		local r = if i % 2 == 0 then wide / 2 else wide / 2 * inner
		outline[i + 1] = V2(x + math.cos(a) * r, y + math.sin(a) * r)
	end
	return outline
end

-- A smooth line through a few points, for organic outlines.
function Stencil.bend(spots: { Vector2 }, steps: number, closed: boolean?): { Vector2 }
	local path = {}
	local n = #spots
	local spans = if closed then n else n - 1
	local function pick(i: number): Vector2
		if closed then
			return spots[(i - 1) % n + 1]
		end
		return spots[math.clamp(i, 1, n)]
	end
	for k = 1, spans do
		local a, b, c, d = pick(k - 1), pick(k), pick(k + 1), pick(k + 2)
		for i = 0, steps - 1 do
			local t = i / steps
			local t2, t3 = t * t, t * t * t
			table.insert(
				path,
				(b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * 0.5
			)
		end
	end
	if not closed then
		table.insert(path, spots[n])
	end
	return path
end

function Stencil.pixels(sheet: Sheet): buffer
	local out = buffer.create(sheet.w * sheet.h * 4)
	local px = sheet.px
	for i = 0, sheet.w * sheet.h * 4 - 1 do
		buffer.writeu8(out, i, floor(min(1, max(0, px[i + 1])) * 255 + 0.5))
	end
	return out
end

return Stencil
