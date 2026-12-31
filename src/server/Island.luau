--!strict
-- Sculpts the island: beach, lawn, stepped hills, footpaths and the sea. Runs once when a server starts.
local Build = require(script.Parent.Build)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Quiz = require(Shared.QuizPlaza)
local Ring = require(Shared.ExhibitLayout).ring
local Island = {}
local V = Vector3.new
local C = CFrame.new
local Material = Enum.Material
local blob = Build.blob

Island.sea = -4

-- Centre, reach and height of each hill. The two tall ones frame the hall.
local hills = {
	{ -98, -178, 94, 69 },
	{ 98, -178, 94, 69 },
	{ 0, -206, 74, 40 },
	{ -172, -104, 66, 34 },
	{ 172, -104, 66, 34 },
	{ -178, 0, 44, 17 },
	{ 164, 52, 40, 15 },
	{ -152, 100, 44, 14 },
}

-- Footpaths as line segments: x, z to x, z.
local paths = {
	{ 0, 118, 0, 140 },
	{ -84, 70, -150, 96 },
	-- Around the gallery to the lighthouse.
	{ 90, 76, 118, 90 },
	{ 118, 90, 152, 80 },
}

-- The one big floor of the lobby. Everything stands around its edge.
Island.floor = { x = 0, z = 28, radius = 88 }

-- Everything in the lobby that has a floor of its own: x, z, radius. Nothing grows through these.
local pads = {
	{ Island.floor.x, Island.floor.z, Island.floor.radius + 4 },
	{ -117, -6, 17 },
	{ 117, -6, 17 },
	{ -66, -78, 10 },
	{ 66, -78, 10 },
	{ 70, 80, 9 },
	{ -70, 80, 10 },
	{ -168, 17, 10 },
	{ Quiz.x, Quiz.z, Quiz.radius + 1 },
	{ Ring.x, Ring.z, Ring.radius + 1 },
	-- The short way from the lobby floor to the gallery.
	{ 96, 48, 9 },
	{ 152, 17, 9 },
	{ -52, 124, 13 },
	{ 51, 118, 11 },
}

-- The way from the arrival mat to each portal. Paw prints follow it.
Island.trails = {
	two = { points = { { -9, 61 }, { -44, 52 }, { -57, 11 } } },
	four = { points = { { 9, 61 }, { 44, 52 }, { 57, 11 } } },
} :: { [string]: { points: { { number } } } }

-- Point on a trail's curve, t from 0 to 1.
function Island.along(trail: { points: { { number } } }, t: number): Vector3
	local points = {}
	for i, p in ipairs(trail.points) do
		points[i] = V(p[1], 0, p[2])
	end
	while #points > 1 do
		for i = 1, #points - 1 do
			points[i] = points[i]:Lerp(points[i + 1], t)
		end
		points[#points] = nil
	end
	return points[1]
end

local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Distance to the nearest footpath.
function Island.path(x: number, z: number): number
	local best = math.huge
	for _, s in ipairs(paths) do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local t = math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2))
	end
	return best
end

-- True under a floor, with an optional margin.
function Island.paved(x: number, z: number, margin: number?): boolean
	local extra = margin or 0
	if math.abs(x) < 53 + extra and z > -108 - extra and z < -38 + extra then
		return true
	end
	for _, pad in ipairs(pads) do
		if (x - pad[1]) ^ 2 + (z - pad[2]) ^ 2 < (pad[3] + extra) ^ 2 then
			return true
		end
	end
	return false
end

-- True on ground that a building or the paving covers, with an optional margin.
function Island.built(x: number, z: number, margin: number?): boolean
	local extra = margin or 0
	return math.abs(x) < 54 + extra and z > -110 - extra and z < -40 or Island.paved(x, z, extra)
end

-- True on or near anything players walk on or up to. Planting keeps off it.
function Island.busy(x: number, z: number, margin: number): boolean
	return Island.built(x, z, margin) or Island.path(x, z) < 4 + margin
end

-- Height of the ground, and how level it is kept there: 1 around the lobby, 0 on the hills and the coast.
function Island.height(x: number, z: number): (number, number)
	local dz = z + 46
	local angle = math.atan2(dz, x)
	local wobble = 11 * math.sin(angle * 3 + 0.8) + 7 * math.sin(angle * 5 + 2.1) + 16 * math.noise(x / 60, z / 60, 3)
	-- A cape in the north-east puts solid ground under the last letter of DRAW.
	wobble += 34 * math.exp(-((angle + 0.76) / 0.3) ^ 2)
	local out = math.sqrt(x * x + dz * dz) - 208 - wobble
	-- Lawn, then a broad beach, then a shelf that drops into deep water.
	local h = -0.6 - 4.6 * smooth(-38, 4, out) - 10 * smooth(4, 34, out)
	local land = 1 - smooth(-44, -8, out)
	local rise = 0
	for _, hill in ipairs(hills) do
		local d = math.sqrt((x - hill[1]) ^ 2 + (z - hill[2]) ^ 2) / hill[3]
		if d < 1 then
			rise += hill[4] * (1 - d * d) ^ 1.5
		end
	end
	rise += math.max(0, math.noise(x / 46, z / 46, 8)) * 10 * land
	-- A few cliffs break up the slopes. Noise moves them so they never line up as stripes.
	local step = 17
	local shift = 9 * math.noise(x / 38, z / 38, 21)
	local level = (rise + shift) / step
	local cliff = (math.floor(level) + smooth(0.32, 0.72, level % 1)) * step - shift
	h += (rise * 0.45 + math.max(0, cliff) * 0.55) * land
	-- Keep the ground level around the plaza, the terrace, the quiz, the gallery and the footpaths.
	local plaza = smooth(138, 164, math.sqrt(x * x + z * z))
	local terrace = math.max(smooth(72, 100, math.abs(x)), smooth(112, 138, -z), smooth(-50, -30, z))
	local quiz = smooth(Quiz.radius + 5, Quiz.radius + 27, Quiz.distance(x, z))
	local ring = smooth(Ring.radius + 5, Ring.radius + 27, math.sqrt((x - Ring.x) ^ 2 + (z - Ring.z) ^ 2))
	local free = math.min(plaza, terrace, quiz, ring)
	h = -0.6 + (h + 0.6) * free
	if h > -0.6 then
		h = -0.6 + (h + 0.6) * smooth(5, 14, Island.path(x, z))
	end
	return h, 1 - free
end

local function skin(x: number, z: number, h: number): Enum.Material
	local slope = math.max(
		math.abs(Island.height(x + 3, z) - Island.height(x - 3, z)),
		math.abs(Island.height(x, z + 3) - Island.height(x, z - 3))
	) / 6
	-- Grass blades would poke through a floor.
	if Island.paved(x, z, -2) then
		return Material.Ground
	elseif h < Island.sea + 2.1 + math.noise(x / 14, z / 14, 5) then
		return Material.Sand
	elseif slope > 1.25 + math.noise(x / 20, z / 20, 13) * 0.5 then
		return Material.Rock
	elseif Island.path(x, z) < 5.5 then
		return Material.Pavement
	end
	return Material.Grass
end

local function sculpt()
	local terrain = workspace.Terrain
	local x0, x1, y0, y1, z0, z1 = -240, 240, -20, 76, -288, 192
	local columns, layers = (x1 - x0) / 4, (y1 - y0) / 4
	-- One slab at a time, so the tables stay small.
	for slab = z0, z1 - 48, 48 do
		local materials: { any }, amounts: { any } = {}, {}
		for i = 1, columns do
			local x = x0 + i * 4 - 2
			local tops, skins = {}, {}
			for k = 1, 12 do
				local h, level = Island.height(x, slab + k * 4 - 2)
				skins[k] = skin(x, slab + k * 4 - 2, h)
				-- Studio draws the surface two studs above the filled part of a voxel. Around the lobby that would
				-- bury the edge of the floor. The coast keeps its shape, because the sea is drawn higher too.
				tops[k] = h - 2 * level
			end
			materials[i], amounts[i] = {}, {}
			for j = 1, layers do
				local floor = y0 + (j - 1) * 4
				local kinds, fills = table.create(12), table.create(12)
				for k = 1, 12 do
					local fill = math.clamp((tops[k] - floor) / 4, 0, 1)
					if fill > 0.02 then
						kinds[k] = if tops[k] - floor > 9 then Material.Rock else skins[k]
						fills[k] = fill
					elseif floor < Island.sea then
						kinds[k], fills[k] = Material.Water, 1
					else
						kinds[k], fills[k] = Material.Air, 0
					end
				end
				materials[i][j], amounts[i][j] = kinds, fills
			end
		end
		terrain:WriteVoxels(Region3.new(V(x0, y0, slab), V(x1, y1, slab + 48)), 4, materials, amounts)
	end
end

local function sea()
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromHex("2FA9DC")
	terrain.WaterTransparency = 0.45
	terrain.WaterReflectance = 0.35
	terrain.WaterWaveSize = 0.16
	terrain.WaterWaveSpeed = 9
	terrain:SetMaterialColor(Material.Grass, Color3.fromHex("6FD14C"))
	terrain:SetMaterialColor(Material.LeafyGrass, Color3.fromHex("5DB069"))
	terrain:SetMaterialColor(Material.Sand, Color3.fromHex("F2DFAE"))
	terrain:SetMaterialColor(Material.Rock, Color3.fromHex("B3A394"))
	terrain:SetMaterialColor(Material.Pavement, Color3.fromHex("E2CDA6"))
	-- Four sheets keep each fill well under the engine's region limit.
	for _, x in ipairs({ -500, 500 }) do
		for _, z in ipairs({ -500, 500 }) do
			terrain:FillBlock(C(x, -20, z), V(1000, 8, 1000), Material.Sand)
			terrain:FillBlock(C(x, -10, z), V(1000, 12, 1000), Material.Water)
		end
	end
end

-- Low islands on the horizon hide the edge of the world.
local function horizon()
	for _, spot in ipairs({
		{ -330, -330, 58 },
		{ 40, -430, 76 },
		{ 370, -270, 62 },
		{ -430, 20, 60 },
		{ 400, 150, 54 },
		{ -250, 330, 50 },
		{ 180, 380, 56 },
	}) do
		local x, z, s = spot[1], spot[2], spot[3]
		blob("FarSand", C(x, -6, z), V(s * 2.5, 8, s * 2), "F0DBA8")
		blob("FarHill", C(x, -3, z), V(s * 1.9, s * 0.95, s * 1.5), "7CC46C")
		blob("FarHill", C(x + s * 0.5, -3, z + s * 0.2), V(s * 1.2, s * 0.6, s), "94D07C")
		blob("FarHill", C(x - s * 0.6, -3, z + s * 0.1), V(s * 0.9, s * 0.45, s * 0.8), "68B566")
	end
end

-- Players may wade in, but not swim off to the horizon.
local function boundary()
	for i = 0, 47 do
		local a = i * math.pi / 24
		local spot = C(0, 26, -46) * CFrame.Angles(0, a, 0) * C(0, 0, 236)
		local wall = Build.hidden("Boundary", V(32, 90, 2), spot, true)
		wall.CanQuery = false
	end
end

function Island.build()
	sea()
	sculpt()
	horizon()
	boundary()
end

return Island
