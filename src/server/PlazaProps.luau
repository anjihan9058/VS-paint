--!strict
-- Scenery with no gameplay: trees, lamps, benches, fence, sea and sky.
local Lighting = game:GetService("Lighting")
local Build = require(script.Parent.Build)
local Props = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local part, disc, blob, animate = Build.part, Build.disc, Build.blob, Build.animate
local ink = "34304F"
local crayons = { "FF7A59", "FFC845", "4FCFAE", "5AA9F7", "B48CF2", "FF8FB8" }

function Props.light()
	Lighting.ClockTime = 14.3
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(92, 88, 112)
	Lighting.OutdoorAmbient = Color3.fromRGB(122, 126, 148)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.25
	Lighting.ShadowSoftness = 0.35
	Lighting.GlobalShadows = true
	local air = Instance.new("Atmosphere")
	air.Density = 0.22
	air.Offset = 0.1
	air.Color = Color3.fromHex("CFE6FF")
	air.Decay = Color3.fromHex("9FC4EE")
	air.Haze = 0.6
	air.Glare = 0
	air.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.08
	grade.Contrast = 0.06
	grade.Parent = Lighting
end

function Props.tree(base: CFrame, size: number, leaf: string, light: string)
	local h = size * 0.95
	disc("Trunk", base * C(0, h / 2, 0), size * 0.24, h, "9A6545", true)
	disc("Root", base * C(0, 0.25, 0), size * 0.36, 0.7, "865539")
	local top = base * C(0, h, 0)
	blob("Leaves", top * C(0, size * 0.32, 0), V(size * 1.15, size, size * 1.15), leaf)
	blob("Leaves", top * C(size * 0.42, size * 0.06, size * 0.12), V(size * 0.74, size * 0.66, size * 0.74), leaf)
	blob("Leaves", top * C(-size * 0.4, size * 0.12, -size * 0.1), V(size * 0.78, size * 0.7, size * 0.78), leaf)
	blob("LeafLight", top * C(-size * 0.12, size * 0.56, size * 0.16), V(size * 0.72, size * 0.52, size * 0.72), light)
end

function Props.bush(base: CFrame, size: number, leaf: string, bloom: string?)
	blob("Bush", base * C(0, size * 0.28, 0), V(size * 1.3, size, size * 1.1), leaf)
	blob("Bush", base * C(size * 0.62, size * 0.16, size * 0.1), V(size * 0.9, size * 0.7, size * 0.85), leaf)
	if bloom then
		for i = 0, 4 do
			local a = i * 1.26
			local spot = base
				* C(math.cos(a) * size * 0.45, size * 0.62 - (i % 2) * size * 0.12, math.sin(a) * size * 0.4)
			blob("Bloom", spot, V(size * 0.2, size * 0.2, size * 0.2), bloom)
		end
	end
end

function Props.flower(base: CFrame, hex: string, phase: number)
	disc("Stem", base * C(0, 0.55, 0), 0.16, 1.1, "4E9E57")
	animate(blob("Petal", base * C(0, 1.15, 0), V(1.05, 0.34, 1.05), hex), "bounce", phase)
	animate(blob("Pollen", base * C(0, 1.27, 0), V(0.42, 0.32, 0.42), "FFD75E"), "bounce", phase)
end

function Props.lamp(base: CFrame)
	disc("LampFoot", base * C(0, 0.3, 0), 1.7, 0.6, ink, true)
	disc("LampPost", base * C(0, 5, 0), 0.42, 9.6, ink, true)
	disc("LampCollar", base * C(0, 9.7, 0), 1.1, 0.35, "FFC845")
	local globe = blob("LampGlobe", base * C(0, 10.8, 0), V(2, 2, 2), "FFF1C2")
	globe.Material = Enum.Material.Neon
	globe.CastShadow = false
	disc("LampCap", base * C(0, 11.85, 0), 0.9, 0.3, ink)
	local glow = Instance.new("PointLight")
	glow.Color = globe.Color
	glow.Range = 18
	glow.Brightness = 0.5
	glow.Parent = globe
end

function Props.bench(base: CFrame, hex: string)
	for i = 0, 2 do
		part("Slat", V(7, 0.32, 0.62), base * C(0, 1.75, -0.7 + i * 0.7), hex, true, Enum.Material.WoodPlanks)
	end
	for i = 0, 1 do
		local back = base * C(0, 2.7 + i * 0.85, -1.2 - i * 0.12) * CFrame.Angles(rad(-8), 0, 0)
		part("Slat", V(7, 0.62, 0.3), back, hex, true, Enum.Material.WoodPlanks)
	end
	for _, side in ipairs({ -1, 1 }) do
		part("BenchLeg", V(0.4, 1.6, 2.1), base * C(side * 2.8, 0.8, -0.1), ink, true)
		part("BenchArm", V(0.4, 2.6, 0.4), base * C(side * 2.8, 2.6, -1.35), ink)
	end
end

function Props.bucket(base: CFrame, hex: string, size: number, spill: boolean?)
	disc("Bucket", base * C(0, size * 0.45, 0), size, size * 0.9, "E9EDF5", true)
	disc("BucketRim", base * C(0, size * 0.9, 0), size * 1.08, size * 0.1, "C4CBDA")
	disc("Paint", base * C(0, size * 0.94, 0), size * 0.92, size * 0.08, hex)
	disc("BucketTag", base * C(0, size * 0.42, 0), size * 1.02, size * 0.34, hex)
	blob("Drip", base * C(size * 0.2, size * 0.76, size * 0.48), V(size * 0.24, size * 0.5, size * 0.12), hex)
	if spill then
		Props.splat(base * C(size * 0.5, 0, size * 1.05), hex, size * 1.5)
	end
end

-- Flat paint puddle. The offset keeps overlapping puddles from flickering.
local layer = 0
function Props.splat(base: CFrame, hex: string, size: number)
	layer = (layer + 1) % 9
	local y = 0.05 + layer * 0.012
	disc("Splat", base * C(0, y, 0), size, 0.06, hex)
	for i = 0, 5 do
		local a = i * 1.05 + size
		local reach = size * (0.5 + (i % 3) * 0.09)
		local d = size * (0.34 - (i % 3) * 0.08)
		disc("Splat", base * C(math.cos(a) * reach, y, math.sin(a) * reach), d, 0.06, hex)
	end
end

function Props.crayon(cf: CFrame, hex: string, length: number)
	disc("Crayon", cf, 1.5, length, hex, true)
	disc("CrayonWrap", cf * C(0, -length * 0.08, 0), 1.58, length * 0.62, "FFF4DA")
	disc("CrayonStripe", cf * C(0, length * 0.2, 0), 1.62, 0.35, ink)
	disc("CrayonStripe", cf * C(0, -length * 0.36, 0), 1.62, 0.35, ink)
	Build.cone("CrayonTip", cf * C(0, length / 2, 0), 1.15, 1.3, 4, hex, 0.45)
end

local function cloud(x: number, y: number, z: number, s: number)
	for i, puff in ipairs({
		{ 0, 0, 1.5, 1 },
		{ -0.95, -0.12, 1.05, 0.7 },
		{ 0.95, -0.1, 1.15, 0.74 },
		{ 0.35, 0.28, 0.95, 0.8 },
	}) do
		local cf = C(x + puff[1] * s, y + puff[2] * s, z + i * 0.4)
		local p = blob("Cloud", cf, V(puff[3] * s, puff[4] * s * 0.72, s), "FFFFFF")
		p.CastShadow = false
		animate(p, "drift", x + z)
	end
end

local function balloon(x: number, y: number, z: number, hex: string, trim: string)
	local base = C(x, y, z)
	local pieces = {
		blob("Balloon", base, V(17, 19, 17), hex),
		blob("Balloon", base * C(0, 1, 0), V(17.6, 6.5, 17.6), trim),
		disc("BalloonNeck", base * C(0, -9, 0), 5, 1.4, trim),
		disc("Basket", base * C(0, -14, 0), 4.4, 3, "B57B4E", false, Enum.Material.WoodPlanks),
		disc("BasketRim", base * C(0, -12.4, 0), 4.8, 0.5, "8D5B3A"),
	}
	for _, side in ipairs({ -1, 1 }) do
		table.insert(pieces, part("Rope", V(0.15, 4, 0.15), base * C(side * 1.9, -11, 0), ink))
	end
	for _, p in ipairs(pieces) do
		p.CastShadow = false
		animate(p, "float", x)
	end
end

local function islet(x: number, z: number, s: number)
	blob("FarSand", C(x, -5, z), V(s * 2.4, 7, s * 2), "F0D8A2")
	blob("FarHill", C(x, -2, z), V(s * 1.8, s * 0.95, s * 1.5), "7CC46C")
	blob("FarHill", C(x + s * 0.5, -2, z + s * 0.2), V(s * 1.1, s * 0.6, s), "94D07C")
	for i = -1, 1 do
		Props.tree(C(x + i * s * 0.36, s * (0.42 - math.abs(i) * 0.09), z + s * 0.1), s * 0.17, "57AE6B", "79C77F")
	end
end

function Props.landscape()
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromHex("2FA4D8")
	terrain.WaterTransparency = 0.35
	terrain.WaterReflectance = 0.25
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	terrain:FillBlock(C(0, -26, 0), V(960, 8, 960), Enum.Material.Sand)
	terrain:FillBlock(C(0, -13, 0), V(960, 18, 960), Enum.Material.Water)

	disc("Beach", C(0, -5, 0), 190, 6, "EFD6A0", true, Enum.Material.Sand)
	disc("Soil", C(0, -2.6, 0), 172, 4, "B98A5E", true)
	disc("Grass", C(0, -0.9, 0), 170, 1.4, "7FC569", true, Enum.Material.Grass)
	-- Crayon fence. An unseen wall behind it keeps players on the island.
	local rng = Random.new(5)
	for i = 0, 53 do
		local a = i * math.pi * 2 / 54
		local cf = C(math.sin(a) * 80, -0.4, math.cos(a) * 80)
		Build.pencil(cf, crayons[i % #crayons + 1], 1.7, rng:NextNumber(4.4, 6.2))
	end
	for i = 0, 35 do
		local a = i * math.pi / 18
		local wall = part("Wall", V(14.6, 40, 1), CFrame.Angles(0, a, 0) * C(0, 18, 81.5), ink, true)
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CastShadow = false
	end

	local greens = { { "58B56B", "7FD084" }, { "46A777", "6CC996" }, { "79BF55", "A1D873" }, { "F492B2", "FFB9CD" } }
	for i = 0, 27 do
		local a = i * math.pi * 2 / 28 + rng:NextNumber(-0.05, 0.05)
		-- Leave the view behind the spawn open.
		if math.cos(a) < 0.86 then
			local r = if i % 2 == 0 then rng:NextNumber(58, 62) else rng:NextNumber(69, 74)
			local tone = greens[if i % 7 == 3 then 4 else i % 3 + 1]
			local base = C(math.sin(a) * r, -0.3, math.cos(a) * r) * CFrame.Angles(0, a * 3, 0)
			Props.tree(base, rng:NextNumber(8.5, 13), tone[1], tone[2])
		end
	end
	for i = 0, 25 do
		local a = i * math.pi * 2 / 26 + 0.1
		local base = C(math.sin(a) * 54.5, -0.3, math.cos(a) * 54.5) * CFrame.Angles(0, a, 0)
		if i % 2 == 0 then
			Props.bush(base, rng:NextNumber(2.6, 3.6), "62B86A", ({ "FF9CC0", "FFFFFF", "FFD75E" })[i % 3 + 1])
		else
			for k = -1, 1 do
				Props.flower(base * C(k * 1.5, 0, math.abs(k) * 0.8), crayons[(i + k) % #crayons + 1], i + k)
			end
		end
	end

	for _, spot in ipairs({
		{ -150, 70, -190, 30 },
		{ -40, 92, -260, 36 },
		{ 90, 78, -220, 32 },
		{ 210, 84, -120, 34 },
		{ -230, 88, -40, 34 },
		{ 180, 72, 90, 28 },
		{ -170, 76, 130, 30 },
		{ 30, 88, 230, 34 },
	}) do
		cloud(spot[1], spot[2], spot[3], spot[4])
	end
	balloon(-78, 52, -96, "FF7A59", "FFE08A")
	balloon(104, 64, -118, "5AA9F7", "FFF4DA")
	islet(-190, -210, 46)
	islet(60, -290, 60)
	islet(250, -130, 48)
	islet(-280, 40, 52)
	islet(210, 210, 44)
end

return Props
