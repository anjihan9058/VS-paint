--!strict
-- Scenery pieces with no gameplay: planting, lamps, furniture, paint and sky.
local Lighting = game:GetService("Lighting")
local Build = require(script.Parent.Build)
local Island = require(script.Parent.Island)
local Props = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, ball, blob, rod, animate = Build.part, Build.disc, Build.ball, Build.blob, Build.rod, Build.animate
local ink, gold = "34304F", "FFC845"
local crayons = { "FF7A59", "FFC845", "4FCFAE", "5AA9F7", "B48CF2", "FF8FB8" }
local greens = { { "5CB56A", "86D47F" }, { "46A777", "6CC996" }, { "79BF55", "A9DC79" } }

function Props.light()
	Lighting.ClockTime = 13.6
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(96, 92, 116)
	Lighting.OutdoorAmbient = Color3.fromRGB(126, 128, 150)
	Lighting.ColorShift_Top = Color3.fromRGB(28, 18, 4)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ShadowSoftness = 0.25
	Lighting.GlobalShadows = true
	local air = Instance.new("Atmosphere")
	air.Density = 0.2
	air.Offset = 0.15
	air.Color = Color3.fromHex("CFE6FF")
	air.Decay = Color3.fromHex("9FC4EE")
	air.Haze = 0.25
	air.Glare = 0.1
	air.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.26
	grade.Contrast = 0.07
	grade.TintColor = Color3.fromHex("FFFAF2")
	grade.Parent = Lighting
	-- The threshold is high on purpose: only neon paint and lamps glow, never the paving.
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 26
	bloom.Threshold = 2
	bloom.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Spread = 0.7
	rays.Parent = Lighting
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.4
	clouds.Density = 0.16
	clouds.Color = Color3.fromHex("FFFFFF")
	clouds.Parent = workspace.Terrain
end

-- Leaves are smooth, like dabs of paint. The grass textures came out dark on phones.
-- Planting ------------------------------------------------------------------------------------------

-- A slim trunk that forks into flat, wide crowns.
function Props.tree(base: CFrame, size: number, leaf: string, light: string)
	local function spot(x: number, y: number, z: number): Vector3
		return (base * C(x * size, y * size, z * size)).Position
	end
	local bark = "7A5038"
	local fork = spot(0.05, 0.62, 0)
	rod("Trunk", spot(0, -0.1, 0), fork, size * 0.13, bark, true)
	ball("Trunk", C(fork), size * 0.13, bark)
	for i, crown in ipairs({
		{ 0.04, 1.44, 0, 1.2, 0.36 },
		{ 0.6, 1.1, 0.12, 0.86, 0.28 },
		{ -0.56, 1.2, -0.1, 0.92, 0.3 },
		{ 0.08, 1.02, -0.5, 0.7, 0.24 },
		{ -0.1, 0.96, 0.52, 0.74, 0.25 },
	}) do
		rod("Branch", fork, spot(crown[1] * 0.9, crown[2], crown[3] * 0.9), size * 0.075, bark)
		local shape = V(crown[4] * size, crown[5] * size, crown[4] * size * 0.9)
		blob("Leaves", C(spot(crown[1], crown[2], crown[3])), shape, if i == 1 or i == 4 then light else leaf)
	end
end

function Props.pine(base: CFrame, size: number, leaf: string)
	disc("Trunk", base * C(0, size * 0.14, 0), size * 0.16, size * 0.4, "7E5138", true, Material.Wood)
	for i = 0, 4 do
		local wide = size * (0.92 - i * 0.18)
		local tier = base * C(0, size * (0.4 + i * 0.24), 0)
		disc("Pine", tier, wide, size * 0.15, leaf)
		disc("Pine", tier * C(0, size * 0.13, 0), wide * 0.72, size * 0.13, leaf)
	end
end

function Props.palm(base: CFrame, size: number)
	local a, b = base * C(size * 0.12, size * 0.55, 0), base * C(size * 0.34, size, 0)
	rod("PalmTrunk", base.Position, a.Position, size * 0.09, "A9774B", true, Material.Wood)
	rod("PalmTrunk", a.Position, b.Position, size * 0.075, "B98455", false, Material.Wood)
	for i = 0, 6 do
		local turn = C(b.Position) * CFrame.Angles(0, i * math.pi * 2 / 7, 0)
		local near = turn * CFrame.Angles(rad(12), 0, 0) * C(0, 0, -size * 0.17)
		local far = turn * C(0, size * 0.02, -size * 0.32) * CFrame.Angles(rad(-34), 0, 0) * C(0, 0, -size * 0.15)
		part("PalmLeaf", V(size * 0.17, size * 0.02, size * 0.34), near, "5CB56A")
		part("PalmLeaf", V(size * 0.12, size * 0.02, size * 0.32), far, "6FC873")
	end
	for i = 0, 2 do
		local spot = b * CFrame.Angles(0, i * 2.1, 0) * C(0, -size * 0.05, size * 0.06)
		ball("Coconut", spot, size * 0.08, "7E5138")
	end
end

function Props.bush(base: CFrame, size: number, leaf: string, bloom: string?)
	ball("Bush", base * C(0, size * 0.22, 0), size * 1.1, leaf)
	ball("Bush", base * C(size * 0.62, size * 0.12, size * 0.12), size * 0.8, leaf)
	ball("Bush", base * C(-size * 0.56, size * 0.1, size * 0.06), size * 0.72, leaf)
	if bloom then
		for i = 0, 6 do
			local turn = CFrame.Angles(0, i * 0.9 - 1.2, 0) * CFrame.Angles(rad(-28 - (i % 3) * 20), 0, 0)
			local spot = base * C((i % 3 - 1) * size * 0.5, size * 0.2, 0) * turn * C(0, 0, size * 0.44)
			ball("Bloom", spot, size * 0.18, bloom)
		end
	end
end

function Props.flower(base: CFrame, hex: string, phase: number)
	disc("Stem", base * C(0, 0.5, 0), 0.14, 1.3, "4E9E57")
	blob("Leaf", base * C(0.3, 0.4, 0) * CFrame.Angles(0, 0, rad(28)), V(0.62, 0.12, 0.3), "68B866")
	local face = base * C(0, 1.15, 0) * CFrame.Angles(math.sin(phase) * 0.3, 0, math.cos(phase) * 0.3)
	blob("Petal", face, V(1.05, 0.34, 1.05), hex)
	blob("Pollen", face * C(0, 0.12, 0), V(0.42, 0.32, 0.42), "FFD75E")
end

-- Furniture -----------------------------------------------------------------------------------------

-- A pencil lamp.
function Props.lamp(base: CFrame, hex: string)
	disc("LampFoot", base * C(0, 0.25, 0), 2.3, 0.7, ink, true)
	disc("LampFoot", base * C(0, 0.75, 0), 1.6, 0.4, gold, true, Material.Metal)
	disc("LampPost", base * C(0, 5.6, 0), 0.7, 9.4, hex, true)
	disc("LampBand", base * C(0, 1.7, 0), 0.82, 0.8, "FFF4DA")
	disc("LampBand", base * C(0, 9.4, 0), 0.82, 0.5, "FFF4DA")
	disc("LampCollar", base * C(0, 10.4, 0), 1.7, 0.4, gold, false, Material.Metal)
	local globe = ball("LampGlobe", base * C(0, 11.6, 0), 1.3, "FFDF9A", Material.Neon)
	globe.CastShadow = false
	local glass = disc("LampGlass", base * C(0, 11.6, 0), 2, 2.2, "FFF6DC", false, Material.Glass)
	glass.Transparency = 0.45
	glass.CastShadow = false
	for i = 0, 3 do
		local turn = CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0)
		part("LampRib", V(0.16, 2.4, 0.16), base * turn * C(0, 11.6, 1.12), ink)
	end
	disc("LampCap", base * C(0, 12.9, 0), 2.6, 0.35, ink)
	Build.cone("LampCap", base * C(0, 13.05, 0), 1.9, 1, 3, ink, 0.3)
	local glow = Instance.new("PointLight")
	glow.Color = globe.Color
	glow.Range = 20
	glow.Brightness = 0.6
	glow.Parent = globe
end

local function seat(cf: CFrame, size: Vector3)
	local s = Instance.new("Seat")
	s.Name = "Sit"
	s.Size = size
	s.CFrame = cf
	s.Anchored = true
	s.Transparency = 1
	s.CanCollide = false
	s.Parent = Build.root
end

function Props.bench(base: CFrame, hex: string)
	for i = 0, 2 do
		part("Slat", V(7.4, 0.32, 0.66), base * C(0, 1.75, -0.74 + i * 0.74), hex, true, Material.WoodPlanks)
	end
	for i = 0, 1 do
		local back = base * C(0, 2.7 + i * 0.88, -1.25 - i * 0.12) * CFrame.Angles(rad(-8), 0, 0)
		part("Slat", V(7.4, 0.66, 0.3), back, hex, true, Material.WoodPlanks)
	end
	for _, side in ipairs({ -1, 1 }) do
		part("BenchLeg", V(0.4, 1.6, 2.1), base * C(side * 3, 0.8, -0.1), ink, true)
		part("BenchArm", V(0.4, 2.6, 0.4), base * C(side * 3, 2.6, -1.4), ink)
		seat(base * C(side * 1.6, 2, 0), V(2.6, 0.3, 2.1))
	end
end

-- Paint ---------------------------------------------------------------------------------------------

function Props.bucket(base: CFrame, hex: string, size: number, spill: boolean?)
	disc("Bucket", base * C(0, size * 0.45, 0), size, size * 0.9, "E9EDF5", true, Material.Metal)
	disc("BucketRim", base * C(0, size * 0.9, 0), size * 1.08, size * 0.1, "C4CBDA", false, Material.Metal)
	disc("Paint", base * C(0, size * 0.94, 0), size * 0.92, size * 0.08, hex)
	disc("BucketTag", base * C(0, size * 0.42, 0), size * 1.02, size * 0.34, hex)
	blob("Drip", base * C(size * 0.2, size * 0.76, size * 0.48), V(size * 0.24, size * 0.5, size * 0.12), hex)
	blob("Drip", base * C(-size * 0.12, size * 0.8, size * 0.5), V(size * 0.18, size * 0.32, size * 0.1), hex)
	if spill then
		Props.splat(base * C(size * 0.5, 0, size * 1.05), hex, size * 1.5)
	end
end

-- Flat paint puddle. The offset keeps overlapping puddles from flickering.
local layer = 0
function Props.splat(base: CFrame, hex: string, size: number)
	layer = (layer + 1) % 9
	local y = 0.14 + layer * 0.02
	disc("Splat", base * C(0, y, 0), size, 0.06, hex)
	-- Fingers of paint with round ends, each a different length, and a drop flung past every other one.
	for i = 0, 8 do
		local a = i * math.pi * 2 / 9 + size
		local reach = size * (0.52 + (i * 5 % 4) * 0.1)
		local d = size * (0.17 + (i * 7 % 3) * 0.06)
		local turn = base * CFrame.Angles(0, a, 0)
		part("Splat", V(d * 0.8, 0.06, reach), turn * C(0, y, reach / 2), hex)
		disc("Splat", turn * C(0, y, reach), d, 0.06, hex)
		if i % 2 == 0 then
			disc("Splat", turn * C(0, y, reach + size * 0.2), d * 0.5, 0.06, hex)
		end
	end
	-- A wet glint.
	local shine = disc("SplatShine", base * C(-size * 0.2, y + 0.02, -size * 0.18), size * 0.2, 0.06, "FFFFFF")
	shine.Transparency = 0.35
end

-- A big flat puddle in one colour: wide soft lobes, three longer runs and a drop flung past each of those.
-- `keep` can leave out an arm by the place of its tip.
function Props.blot(base: CFrame, hex: string, size: number, keep: ((Vector3) -> boolean)?)
	layer = (layer + 1) % 9
	local y = 0.1 + layer * 0.012
	disc("Splat", base * C(0, y, 0), size * 1.3, 0.12, hex)
	for i = 0, 8 do
		local a = i * math.pi * 2 / 9 + math.sin(i * 2.3 + size) * 0.14
		local long = i % 3 == 1
		local reach = size * (if long then 0.98 + (i % 2) * 0.16 else 0.5 + (i * 5 % 4) * 0.07)
		local d = size * (if long then 0.27 else 0.5 + (i * 7 % 3) * 0.07)
		local turn = base * CFrame.Angles(0, a, 0)
		if not keep or keep((turn * C(0, 0, reach + d * 0.5)).Position) then
			disc("Splat", turn * C(0, y, reach), d, 0.12, hex)
			if long then
				-- The run is wide at its root and narrow at its tip.
				part("Splat", V(d * 0.8, 0.12, reach), turn * C(0, y, reach / 2), hex)
				disc("Splat", turn * C(0, y, reach * 0.72), d * 1.15, 0.12, hex)
				if not keep then
					disc("Splat", turn * C(0, y, reach + size * 0.32), size * 0.15, 0.12, hex)
				end
			end
		end
	end
end

-- A brush standing on its handle, with paint on the bristles.
function Props.brush(base: CFrame, hex: string, size: number, length: number)
	local wood, metal = "F2B66D", "D5DBE8"
	ball("BrushHandle", base * C(0, size * 0.3, 0), size * 0.6, wood)
	disc("BrushHandle", base * C(0, length * 0.2, 0), size * 0.6, length * 0.34, wood, true)
	disc("BrushHandle", base * C(0, length * 0.52, 0), size * 0.78, length * 0.34, wood, true)
	disc("BrushBand", base * C(0, length * 0.37, 0), size * 0.86, size * 0.3, hex)
	disc("BrushCollar", base * C(0, length * 0.79, 0), size * 0.94, length * 0.22, metal, true)
	for _, t in ipairs({ 0.71, 0.87 }) do
		disc("BrushCollar", base * C(0, length * t, 0), size * 1.04, size * 0.16, "AEB7CA")
	end
	disc("BrushHair", base * C(0, length * 0.92, 0), size, length * 0.08, "F4E2C0")
	blob("BrushPaint", base * C(0, length + size * 0.35, 0), V(size * 1.25, size * 2.3, size * 1.25), hex)
	blob("BrushPaint", base * C(size * 0.2, length - size * 0.5, size * 0.42), V(size * 0.3, size, size * 0.3), hex)
	Build.cone("BrushPaint", base * C(0, length + size * 0.9, 0), size * 0.9, size * 1.1, 5, hex, 0.3)
end

function Props.crayon(cf: CFrame, hex: string, length: number)
	disc("Crayon", cf, 1.5, length, hex, true)
	disc("CrayonWrap", cf * C(0, -length * 0.08, 0), 1.58, length * 0.62, "FFF4DA")
	disc("CrayonStripe", cf * C(0, length * 0.2, 0), 1.62, 0.35, ink)
	disc("CrayonStripe", cf * C(0, -length * 0.36, 0), 1.62, 0.35, ink)
	Build.cone("CrayonTip", cf * C(0, length / 2, 0), 1.15, 1.3, 4, hex, 0.45)
end

-- Sky and motion ------------------------------------------------------------------------------------

function Props.balloon(x: number, y: number, z: number, hex: string, trim: string)
	local base = C(x, y, z)
	local pieces = {
		ball("Balloon", base, 20, hex),
		disc("BalloonNeck", base * C(0, -10, 0), 6, 1.4, trim),
		part("Basket", V(4, 3, 4), base * C(0, -15.5, 0), "B57B4E", false, Material.WoodPlanks),
		part("BasketRim", V(4.6, 0.5, 4.6), base * C(0, -13.9, 0), "8D5B3A"),
	}
	-- Coloured gores: thin upright discs just proud of the envelope.
	for i = 0, 2 do
		local gore = disc("BalloonGore", base * CFrame.Angles(0, i * math.pi / 3, 0), 20.35, 2.6, trim)
		gore.CFrame = base * CFrame.Angles(0, i * math.pi / 3, 0)
		table.insert(pieces, gore)
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local rope = part("Rope", V(0.15, 4.4, 0.15), base * C(sx * 1.9, -12.4, sz * 1.9), ink)
			table.insert(pieces, rope)
		end
	end
	for _, p in ipairs(pieces) do
		p.CastShadow = false
		animate(p, "float", x)
	end
end

-- A small heap of round puffs. A few of these are the only clouds with a shape of their own.
function Props.cloud(x: number, y: number, z: number, size: number)
	for _, puff in ipairs({
		{ 0, 0.16, 1.5, 0.95 },
		{ -0.8, 0, 1, 0.66 },
		{ 0.82, 0.02, 1.1, 0.7 },
		{ 0.1, -0.1, 2.5, 0.5 },
	}) do
		local wide, tall = puff[3] * size, puff[4] * size
		local p = blob("Cloud", C(x + puff[1] * size, y + puff[2] * size, z), V(wide, tall, wide * 0.7), "FFFFFF")
		p.CastShadow = false
		animate(p, "drift", x)
	end
end

-- A folded sheet that glides around the plaza.
function Props.plane(height: number, radius: number, phase: number, hex: string)
	local pivot = C(0, height, 0) * CFrame.Angles(0, phase, 0)
	local base = pivot * C(radius, 0, 0)
	for _, side in ipairs({ -1, 1 }) do
		local wing = base * CFrame.Angles(0, 0, side * rad(-14)) * C(side * 1.05, 0, 0)
		local turn = CFrame.Angles(0, 0, side * math.pi / 2)
		local sheet = Build.wedge("PaperPlane", V(0.12, 2.1, 5), wing * turn, "FFFFFF")
		local keel = Build.wedge("PaperPlane", V(0.1, 1.1, 5), base * C(0, -0.5, 0) * CFrame.Angles(0, 0, math.pi), hex)
		for _, p in ipairs({ sheet, keel }) do
			p.CastShadow = false
			animate(p, "orbit", phase, pivot)
		end
	end
end

function Props.butterfly(spot: Vector3, hex: string, phase: number)
	local pivot = C(spot)
	for _, side in ipairs({ -1, 1 }) do
		local wing = blob("Butterfly", pivot * C(side * 0.34, 0, 0), V(0.62, 0.06, 0.8), hex)
		wing.CastShadow = false
		animate(wing, if side < 0 then "flapLeft" else "flapRight", phase, pivot)
	end
end

function Props.banner(base: CFrame, hex: string, trim: string, height: number)
	disc("BannerFoot", base * C(0, 0.4, 0), 2, 0.8, ink, true)
	disc("BannerPole", base * C(0, height / 2, 0), 0.4, height, "FFF4DA", true)
	ball("BannerKnob", base * C(0, height + 0.3, 0), 0.9, gold, Material.Metal)
	part("BannerArm", V(4.6, 0.3, 0.3), base * C(0, height - 0.9, 0.35), gold, false, Material.Metal)
	local cloth = base * C(0, height - 5.6, 0.4)
	part("Banner", V(4, 9, 0.16), cloth, hex, false, Material.Fabric)
	part("BannerTrim", V(4, 0.7, 0.2), cloth * C(0, 4, 0), trim, false, Material.Fabric)
	for _, side in ipairs({ -1, 1 }) do
		local tail = cloth * C(side * 1, -5.2, 0) * CFrame.Angles(0, side * math.pi / 2, math.pi)
		Build.wedge("Banner", V(0.16, 1.4, 2), tail, hex, false, Material.Fabric)
	end
	Build.pixels(
		"BannerMark",
		cloth * C(0, -1.7, 0.1),
		{ "..#..", ".###.", "#####", ".###.", "..#.." },
		0.62,
		{ ["#"] = trim },
		function()
			return 0.12
		end
	)
end

-- Fills the lawn, the hills and the beach.
function Props.landscape()
	local rng = Random.new(8)
	local function ground(x: number, z: number): CFrame
		return C(x, Island.height(x, z) - 0.2, z) * CFrame.Angles(0, x * 0.37 + z, 0)
	end
	local function clear(x: number, z: number, margin: number): boolean
		if Island.busy(x, z, margin) then
			return false
		end
		-- Nothing tall stands in front of the hall.
		return not (z < -96 and math.abs(x) < 62)
	end
	-- Trees on a loose spiral, so they never line up and never crowd.
	local planted = 0
	for i = 0, 100 do
		local a = i * 2.39996
		local r = 128 + 58 * math.sqrt(i / 100)
		local x, z = math.sin(a) * r, -20 + math.cos(a) * r * 0.94
		local h = Island.height(x, z)
		-- The two tall hills beside the hall stay bare, so the skyline is calm.
		local bare = z < -120 and math.abs(math.abs(x) - 98) < 50
		if h > -1.2 and clear(x, z, 11) and not bare and planted < 34 then
			planted += 1
			local size = rng:NextNumber(10, 16)
			if h > 14 or i % 7 == 2 then
				Props.pine(ground(x, z), size * 1.05, if i % 2 == 0 then "3F9A6B" else "4DAA6E")
			elseif i % 6 == 3 then
				Props.tree(ground(x, z), size, "F59ABB", "FFC4D6")
			else
				local tone = greens[i % 3 + 1]
				Props.tree(ground(x, z), size, tone[1], tone[2])
			end
		end
	end
	-- A few round trees frame the lobby. The lawn around the floor stays open.
	for i, spot in ipairs({
		{ -152, -8 },
		{ 157, 40 },
		{ -108, 100 },
		{ 100, 104 },
		{ -78, 122 },
		{ 80, 122 },
		{ -122, -34 },
		{ 124, -36 },
	}) do
		local tone = greens[i % 3 + 1]
		Props.tree(ground(spot[1], spot[2]), 15 + i % 3 * 2, tone[1], tone[2])
	end
	for i = 0, 11 do
		local a = i * math.pi * 2 / 12 + 0.07
		local r = 116 + (i % 3) * 5
		local x, z = math.sin(a) * r, math.cos(a) * r
		if clear(x, z, 5) then
			local base = C(x, -0.6, z) * CFrame.Angles(0, a, 0)
			if i % 3 == 0 then
				Props.bush(base, rng:NextNumber(3.2, 4.6), "62B86A", ({ "FF9CC0", "FFFFFF", "FFD75E" })[i % 2 + 1])
			else
				for k = -1, 1 do
					Props.flower(base * C(k * 1.5, 0, math.abs(k) * 0.9), crayons[(i + k) % #crayons + 1], i + k)
				end
			end
		end
	end
	for _, spot in ipairs({
		{ -34, 142, 17 },
		{ -58, 136, 14 },
		{ 36, 144, 16 },
		{ 74, 128, 15 },
		{ -112, 118, 16 },
		{ 128, 108, 14 },
	}) do
		Props.palm(ground(spot[1], spot[2]), spot[3])
	end
	-- Boulders at the foot of the hills.
	for i = 0, 11 do
		local x = (i - 5.5) * 27
		local z = -112 - rng:NextNumber(0, 14)
		if math.abs(x) > 62 then
			local s = rng:NextNumber(4, 8)
			ball("Boulder", ground(x, z) * C(0, s * 0.1, 0), s, "B3A394", Material.Rock)
			ball("Boulder", ground(x + s * 0.7, z + 1) * C(0, 0, 0), s * 0.6, "C2B3A2", Material.Rock)
		end
	end
	Props.balloon(-150, 96, -120, "FF7A59", "FFE08A")
	Props.balloon(168, 112, -96, "5AA9F7", "FFF4DA")
	Props.balloon(70, 128, -260, "B48CF2", "FFC4D6")
	for _, spot in ipairs({
		{ -70, 104, -290, 44 },
		{ 150, 92, -270, 38 },
		{ -230, 90, -40, 40 },
		{ 220, 104, 60, 42 },
		{ 20, 96, 250, 46 },
	}) do
		Props.cloud(spot[1], spot[2], spot[3], spot[4])
	end
	Props.plane(27, 40, 0, "FF7A59")
	Props.plane(34, 55, 2.2, "5AA9F7")
	Props.plane(41, 47, 4.3, "4FCFAE")
	for i = 0, 7 do
		local a = i * 0.8 + 0.3
		Props.butterfly(V(math.sin(a) * 67, 3 + i % 3, math.cos(a) * 67), crayons[i % 6 + 1], i * 1.7)
	end
end

return Props
