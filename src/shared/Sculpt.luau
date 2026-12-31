--!strict
-- Small sculpting kit: smooth tubes, sheets, lathes and cut gems with a colour on every corner.
-- Pure geometry, so tests and previews run it outside Roblox. The client turns the result into meshes.
local Sculpt = {}
local V = Vector3.new

export type Clay = {
	verts: { Vector3 },
	tones: { Color3 },
	-- Corner indices, three for each triangle.
	tris: { number },
}
type Tone = (number, number) -> Color3
export type Paint = string | { string } | Tone

local tau = math.pi * 2
-- Below 1 the same shapes come out with fewer triangles, for people far away.
local detail = 1

function Sculpt.setDetail(share: number)
	detail = share
end

local function count(full: number, least: number): number
	return math.max(math.min(full, least), math.floor(full * detail + 0.5))
end

-- Any point on a row of colours, 0 to 1.
function Sculpt.mix(stops: { string }, at: number): Color3
	local spot = math.clamp(at, 0, 1) * (#stops - 1)
	local low = math.min(math.floor(spot), #stops - 2)
	if #stops == 1 then
		return Color3.fromHex(stops[1])
	end
	return Color3.fromHex(stops[low + 1]):Lerp(Color3.fromHex(stops[low + 2]), spot - low)
end

local function toner(paint: Paint): Tone
	if type(paint) == "function" then
		return paint
	elseif type(paint) == "string" then
		local tone = Color3.fromHex(paint)
		return function()
			return tone
		end
	end
	local stops = paint :: { string }
	return function(along)
		return Sculpt.mix(stops, along)
	end
end

function Sculpt.new(): Clay
	return { verts = {}, tones = {}, tris = {} }
end

local function corner(clay: Clay, spot: Vector3, tone: Color3): number
	table.insert(clay.verts, spot)
	table.insert(clay.tones, tone)
	return #clay.verts
end

local function face(clay: Clay, a: number, b: number, c: number)
	local v = clay.verts
	if (v[b] - v[a]):Cross(v[c] - v[a]).Magnitude > 1e-7 then
		table.insert(clay.tris, a)
		table.insert(clay.tris, b)
		table.insert(clay.tris, c)
	end
end

-- Closed shapes always face outwards, whatever order their corners came in.
local function outward(clay: Clay, first: number)
	local v, t = clay.verts, clay.tris
	local volume = 0
	local base = if t[first] then v[t[first]] else V(0, 0, 0)
	for i = first, #t, 3 do
		volume += (v[t[i]] - base):Dot((v[t[i + 1]] - base):Cross(v[t[i + 2]] - base))
	end
	if volume < 0 then
		for i = first, #t, 3 do
			t[i + 1], t[i + 2] = t[i + 2], t[i + 1]
		end
	end
end

-- A smooth curve through a few points.
function Sculpt.curve(spots: { Vector3 }, steps: number): { Vector3 }
	local path = {}
	local n = #spots
	for i = 0, steps do
		local at = i / steps * (n - 1)
		local k = math.min(math.floor(at), n - 2)
		local t = at - k
		local b, c = spots[k + 1], spots[k + 2]
		local a, d = spots[k] or (b * 2 - c), spots[k + 3] or (c * 2 - b)
		local t2, t3 = t * t, t * t * t
		table.insert(
			path,
			(b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * 0.5
		)
	end
	return path
end

-- A tube along a path. `wide(t, a)` is its radius, `flat` squashes it across `up`.
function Sculpt.tube(
	clay: Clay,
	path: { Vector3 },
	wide: (number, number) -> number,
	sides: number,
	paint: Paint,
	flat: number?,
	up: Vector3?
)
	local tone, first, squash = toner(paint), #clay.tris + 1, flat or 1
	sides = count(sides, 4)
	if detail < 1 and #path > 5 then
		local short = {}
		for i = 1, #path - 1, 2 do
			table.insert(short, path[i])
		end
		table.insert(short, path[#path])
		path = short
	end
	local n = #path
	local side = up or V(0, 0, 1)
	local rings = {}
	for i, spot in ipairs(path) do
		local way = (path[math.min(i + 1, n)] - path[math.max(i - 1, 1)]).Unit
		side = side - way * side:Dot(way)
		if side.Magnitude < 1e-3 then
			side = if math.abs(way.Y) < 0.9 then V(0, 1, 0):Cross(way) else V(1, 0, 0):Cross(way)
		end
		side = side.Unit
		local across = way:Cross(side)
		local t = (i - 1) / (n - 1)
		local ring = {}
		for k = 0, sides - 1 do
			local a = k / sides * tau
			local r = wide(t, a)
			ring[k + 1] =
				corner(clay, spot + across * math.cos(a) * r + side * math.sin(a) * r * squash, tone(t, k / sides))
		end
		rings[i] = ring
	end
	for i = 1, n - 1 do
		for k = 1, sides do
			local a, b = rings[i][k], rings[i][k % sides + 1]
			local c, d = rings[i + 1][k], rings[i + 1][k % sides + 1]
			face(clay, a, b, d)
			face(clay, a, d, c)
		end
	end
	for _, cap in ipairs({ 1, n }) do
		local middle = corner(clay, path[cap], tone((cap - 1) / (n - 1), 0))
		for k = 1, sides do
			local a, b = rings[cap][k], rings[cap][k % sides + 1]
			if cap == 1 then
				face(clay, middle, b, a)
			else
				face(clay, middle, a, b)
			end
		end
	end
	outward(clay, first)
end

-- Turned on a wheel around +Y of `at`. The profile lists height and radius. `reach` bends each ring.
function Sculpt.lathe(
	clay: Clay,
	at: CFrame,
	profile: { { number } },
	sides: number,
	paint: Paint,
	reach: ((number, number) -> (number, number))?
)
	local tone, first = toner(paint), #clay.tris + 1
	sides = count(sides, 6)
	local rings = {}
	for i, step in ipairs(profile) do
		local t = (i - 1) / (#profile - 1)
		local ring = {}
		for k = 0, sides - 1 do
			local a = k / sides * tau
			local more, lift = 1, 0
			if reach then
				more, lift = reach(t, a)
			end
			local r = step[2] * more
			ring[k + 1] = corner(
				clay,
				at * V(math.sin(a) * r, step[1] + lift, -math.cos(a) * r * (step[3] or 1)),
				tone(t, k / sides)
			)
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, sides do
			local a, b = rings[i][k], rings[i][k % sides + 1]
			local c, d = rings[i + 1][k], rings[i + 1][k % sides + 1]
			face(clay, a, b, d)
			face(clay, a, d, c)
		end
	end
	for _, cap in ipairs({ 1, #rings }) do
		if profile[cap][2] > 0.02 then
			local middle = corner(clay, at * V(0, profile[cap][1], 0), tone((cap - 1) / (#profile - 1), 0))
			for k = 1, sides do
				local a, b = rings[cap][k], rings[cap][k % sides + 1]
				if cap == 1 then
					face(clay, middle, b, a)
				else
					face(clay, middle, a, b)
				end
			end
		end
	end
	outward(clay, first)
end

function Sculpt.ball(clay: Clay, at: CFrame, size: Vector3, paint: Paint, sides: number?)
	local profile = {}
	local rings = math.max(4, math.floor(count(sides or 12, 6) * 0.6))
	for i = 0, rings do
		local a = i / rings * math.pi
		profile[i + 1] = { -math.cos(a) * size.Y / 2, math.max(0.001, math.sin(a)) * size.X / 2, size.Z / size.X }
	end
	Sculpt.lathe(clay, at, profile, sides or 12, paint)
end

-- A bent sheet seen from both sides. `shape(u, v)` runs over 0 to 1 in both directions.
function Sculpt.sheet(
	clay: Clay,
	columns: number,
	rows: number,
	thick: number,
	shape: (number, number) -> Vector3,
	paint: Paint,
	lining: Paint?
)
	local tone = toner(paint)
	columns, rows = count(columns, 4), count(rows, 3)
	local inner = if lining then toner(lining) else tone
	local grid: { { Vector3 } } = {}
	for i = 0, columns do
		grid[i] = {}
		for j = 0, rows do
			grid[i][j] = shape(i / columns, j / rows)
		end
	end
	local front, back: any = {}, {}
	for i = 0, columns do
		front[i], back[i] = {}, {}
		for j = 0, rows do
			local across = grid[math.min(i + 1, columns)][j] - grid[math.max(i - 1, 0)][j]
			local down = grid[i][math.min(j + 1, rows)] - grid[i][math.max(j - 1, 0)]
			local out = across:Cross(down)
			out = if out.Magnitude > 1e-6 then out.Unit * thick / 2 else V(0, 0, 0)
			local u, v = i / columns, j / rows
			front[i][j] = corner(clay, grid[i][j] + out, tone(v, u))
			back[i][j] = corner(clay, grid[i][j] - out, inner(v, u))
		end
	end
	for i = 0, columns - 1 do
		for j = 0, rows - 1 do
			local a, b, c, d = front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1]
			face(clay, a, b, c)
			face(clay, a, c, d)
			a, b, c, d = back[i][j], back[i + 1][j], back[i + 1][j + 1], back[i][j + 1]
			face(clay, a, c, b)
			face(clay, a, d, c)
		end
	end
end

-- A cut stone along +Y with flat faces: a point at each end and its widest ring at `belly`.
function Sculpt.gem(
	clay: Clay,
	at: CFrame,
	long: number,
	wide: number,
	deep: number,
	belly: number,
	sides: number,
	low: string,
	high: string
)
	local first = #clay.tris + 1
	local dark, light = Color3.fromHex(low), Color3.fromHex(high)
	local white = Color3.new(1, 1, 1)
	local function ring(k: number, height: number, share: number): Vector3
		local a = (k + 0.5) / sides * tau
		return at * V(math.cos(a) * wide / 2 * share, long * height, math.sin(a) * deep / 2 * share)
	end
	local top = math.min(0.94, belly + 0.2)
	for k = 0, sides - 1 do
		-- Every facet catches a little more or less light than the one beside it.
		local shine = 0.5 + 0.5 * math.cos(k * 2.4 + long * 3)
		local function cut(a: Vector3, b: Vector3, c: Vector3, ta: Color3, tb: Color3, tc: Color3)
			face(clay, corner(clay, a, ta), corner(clay, b, tb), corner(clay, c, tc))
		end
		local tone = dark:Lerp(light, 0.45):Lerp(white, shine * 0.22)
		local tip = light:Lerp(white, 0.1 + shine * 0.4)
		local deepTone = dark:Lerp(light, shine * 0.2)
		local a, b = ring(k, belly, 1), ring(k + 1, belly, 1)
		local c, d = ring(k, top, 0.72), ring(k + 1, top, 0.72)
		cut(at.Position, a, b, deepTone, tone, tone)
		cut(a, d, b, tone, tip, tone)
		cut(a, c, d, tone, tip, tip)
		cut(at * V(0, long, 0), d, c, white, tip, tip)
	end
	outward(clay, first)
end

-- A plump flat shape from an outline in the XY plane of `at`, raised in the middle on both sides.
function Sculpt.puff(clay: Clay, at: CFrame, outline: { Vector2 }, thick: number, edge: string, centre: string)
	local first = #clay.tris + 1
	local rim, heart = Color3.fromHex(edge), Color3.fromHex(centre)
	local ring = {}
	for i, p in ipairs(outline) do
		ring[i] = corner(clay, at * V(p.X, p.Y, 0), rim)
	end
	for side = -1, 1, 2 do
		local middle = corner(clay, at * V(0, 0, side * thick / 2), heart)
		for i = 1, #ring do
			local a, b = ring[i], ring[i % #ring + 1]
			if side == 1 then
				face(clay, middle, a, b)
			else
				face(clay, middle, b, a)
			end
		end
	end
	outward(clay, first)
end

function Sculpt.star(points: number, wide: number, inner: number): { Vector2 }
	local outline = {}
	for i = 0, points * 2 - 1 do
		local a = i / points * math.pi + math.pi / 2
		local r = if i % 2 == 0 then wide / 2 else wide / 2 * inner
		outline[i + 1] = Vector2.new(math.cos(a) * r, math.sin(a) * r)
	end
	return outline
end

-- Gives the triangles from `first` on their own corners, so every face stays flat.
function Sculpt.facet(clay: Clay, first: number)
	for i = first, #clay.tris do
		local old = clay.tris[i]
		clay.tris[i] = corner(clay, clay.verts[old], clay.tones[old])
	end
end

-- Copies everything to the other side of the body.
function Sculpt.mirror(clay: Clay): Clay
	local copy = Sculpt.new()
	for i, spot in ipairs(clay.verts) do
		copy.verts[i] = V(-spot.X, spot.Y, spot.Z)
		copy.tones[i] = clay.tones[i]
	end
	for i = 1, #clay.tris, 3 do
		copy.tris[i], copy.tris[i + 1], copy.tris[i + 2] = clay.tris[i], clay.tris[i + 2], clay.tris[i + 1]
	end
	return copy
end

-- Adds a copy of `other` to `clay`.
function Sculpt.join(clay: Clay, other: Clay)
	local base = #clay.verts
	table.move(other.verts, 1, #other.verts, base + 1, clay.verts)
	table.move(other.tones, 1, #other.tones, base + 1, clay.tones)
	for _, i in ipairs(other.tris) do
		table.insert(clay.tris, i + base)
	end
end

-- Moves the middle of the shape to the origin and says where it was and how big it is.
function Sculpt.centre(clay: Clay): (Vector3, Vector3)
	local low, high = clay.verts[1], clay.verts[1]
	for _, spot in ipairs(clay.verts) do
		low, high = low:Min(spot), high:Max(spot)
	end
	local middle = (low + high) / 2
	for i, spot in ipairs(clay.verts) do
		clay.verts[i] = spot - middle
	end
	return middle, high - low
end

return Sculpt
