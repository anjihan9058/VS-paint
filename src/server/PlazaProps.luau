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
	Lighting.ClockTime = 14.6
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
	air.Density = 0.24
	air.Offset = 0.15
	air.Color = Color3.fromHex("CFE6FF")
	air.Decay = Color3.fromHex("9FC4EE")
	air.Haze = 0.7
	air.Glare = 0.1
	air.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.12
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
	clouds.Cover = 0.56
	clouds.Density = 0.42
	clouds.Color = Color3.fromHex("FFFFFF")
	clouds.Parent = workspace.Terrain
end

-- Leaves are smooth, like dabs of paint. The grass textures came out dark on phones.
-- Planting ------------------------------------------------------------------------------------------

function Props.tree(base: CFrame, size: number, leaf: string, light: string)
	local function spot(x: number, y: number, z: number): Vector3
		return (base * C(x * size, y * size, z * size)).Position
	end
	rod("Trunk", spot(0, -0.1, 0), spot(0.03, 0.62, 0), size * 0.17, "8C5B3E", true, Material.Wood)
	rod("Branch", spot(0.03, 0.5, 0), spot(0.32, 0.84, 0.08), size * 0.1, "8C5B3E", false, Material.Wood)
	rod("Branch", spot(0.03, 0.55, 0), spot(-0.3, 0.9, -0.06), size * 0.09, "8C5B3E", false, Material.Wood)
	for i, puff in ipairs({
		{ 0, 1.12, 0, 0.98 },
		{ 0.42, 0.96, 0.1, 0.66 },
		{ -0.42, 1, -0.06, 0.7 },
		{ 0.06, 0.95, -0.4, 0.62 },
		{ -0.06, 0.92, 0.4, 0.6 },
		{ 0.12, 1.42, 0.06, 0.66 },
	}) do
		local tint = if i == 6 or i == 2 then light else leaf
		ball("Leaves", C(spot(puff[1], puff[2], puff[3])), puff[4] * size, tint)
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

function Props.hedge(base: CFrame, length: number, bloom: string)
	part("Hedge", V(length, 2, 1.8), base * C(0, 1, 0), "55AC62", true)
	part("HedgeTop", V(length - 0.5, 0.5, 1.3), base * C(0, 2.2, 0), "74C774")
	local count = math.floor(length / 2.2)
	for i = 1, count do
		local x = (i - (count + 1) / 2) * 2.2
		ball("Bloom", base * C(x, 1.5 + (i % 2) * 0.5, 0.95), 0.55, bloom)
	end
end

function Props.flower(base: CFrame, hex: string, phase: number)
	disc("Stem", base * C(0, 0.5, 0), 0.14, 1.3, "4E9E57")
	blob("Leaf", base * C(0.3, 0.4, 0) * CFrame.Angles(0, 0, rad(28)), V(0.62, 0.12, 0.3), "68B866")
	local face = base * C(0, 1.15, 0) * CFrame.Angles(math.sin(phase) * 0.3, 0, math.cos(phase) * 0.3)
	blob("Petal", face, V(1.05, 0.34, 1.05), hex)
	blob("Pollen", face * C(0, 0.12, 0), V(0.42, 0.32, 0.42), "FFD75E")
end

-- Raised round bed. Two rings of flowers around a clipped bush.
function Props.bed(base: CFrame, radius: number, first: string, second: string)
	Build.ring("BedWall", base * C(0, -0.4, 0), radius, 0.8, 1.5, 14, { "FFF4DA", "F3DDB4" }, true, Material.Limestone)
	disc("BedSoil", base * C(0, 0.4, 0), radius * 2, 0.9, "7A5440", true, Material.Ground)
	ball("BedBush", base * C(0, 1.5, 0), radius * 0.95, "5CB56A")
	ball("BedBush", base * C(0, 2.5, 0), radius * 0.66, "86D47F")
	local count = math.floor(radius * 3)
	for i = 0, count - 1 do
		local turn = CFrame.Angles(0, i * math.pi * 2 / count, 0)
		Props.flower(base * turn * C(0, 0.7, radius * 0.72), if i % 2 == 0 then first else second, i * 0.7)
	end
end

-- Furniture -----------------------------------------------------------------------------------------

-- A pencil lamp. String lights hang from the returned point.
function Props.lamp(base: CFrame, hex: string): Vector3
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
	return (base * C(0, 12.6, 0)).Position
end

-- Slack wires with little bulbs between neighbouring points.
function Props.strings(points: { Vector3 }, sag: number)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local bulbs = math.max(3, math.floor((b - a).Magnitude / 3.4))
		local last = a
		for k = 1, bulbs do
			local t = k / bulbs
			local spot = a:Lerp(b, t) - V(0, sag * 4 * t * (1 - t), 0)
			local wire = rod("Wire", last, spot, 0.12, ink)
			wire.CastShadow = false
			wire.CanQuery = false
			last = spot
			if k < bulbs then
				local bulb = ball("Bulb", C(spot - V(0, 0.42, 0)), 0.72, crayons[(i + k) % 6 + 1], Material.Neon)
				bulb.CastShadow = false
				bulb.CanQuery = false
			end
		end
	end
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

function Props.parasol(base: CFrame, first: string, second: string)
	disc("TableFoot", base * C(0, 0.15, 0), 2.4, 0.3, ink, true)
	disc("TablePole", base * C(0, 5, 0), 0.34, 10, "FFF4DA", true)
	disc("TableTop", base * C(0, 3, 0), 5.4, 0.35, "FFF4DA", true)
	disc("TableRim", base * C(0, 2.8, 0), 5.7, 0.2, first)
	Build.tent("Parasol", base * C(0, 11.4, 0), 6.4, 2.8, { first, second }, 8)
	ball("ParasolTip", base * C(0, 11.6, 0), 0.8, gold, Material.Metal)
	for i = 0, 2 do
		local spot = base * CFrame.Angles(0, i * math.pi * 2 / 3, 0) * C(0, 0, 4.4)
		disc("StoolLeg", spot * C(0, 0.8, 0), 0.5, 1.6, ink, true)
		disc("Stool", spot * C(0, 1.8, 0), 2.3, 0.45, if i % 2 == 0 then first else second, true)
		seat(spot * C(0, 2.15, 0), V(1.9, 0.25, 1.9))
	end
	-- Cups of crayons to share.
	disc("Cup", base * C(0.9, 3.7, 0.9), 0.8, 1, second)
	for i = 0, 2 do
		local lean = CFrame.Angles(rad(8 * (i - 1)), 0, rad(10 * (i - 1)))
		disc("CupCrayon", base * C(0.9, 4.4, 0.9) * lean, 0.2, 1.4, crayons[i * 2 + 1])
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

-- A big flat puddle with a few round arms, in one colour.
function Props.blot(base: CFrame, hex: string, size: number)
	layer = (layer + 1) % 9
	local y = 0.1 + layer * 0.012
	disc("Splat", base * C(0, y, 0), size * 1.15, 0.12, hex)
	for i = 0, 6 do
		local a = i * math.pi * 2 / 7 + math.sin(i * 2.3 + size) * 0.22
		local reach = size * (0.62 + (i * 5 % 4) * 0.13)
		local d = size * (0.3 + (i * 3 % 4) * 0.045)
		local turn = base * CFrame.Angles(0, a, 0)
		part("Splat", V(d * 0.86, 0.12, reach), turn * C(0, y, reach / 2), hex)
		disc("Splat", turn * C(0, y, reach), d * 1.12, 0.12, hex)
	end
end

function Props.crayon(cf: CFrame, hex: string, length: number)
	disc("Crayon", cf, 1.5, length, hex, true)
	disc("CrayonWrap", cf * C(0, -length * 0.08, 0), 1.58, length * 0.62, "FFF4DA")
	disc("CrayonStripe", cf * C(0, length * 0.2, 0), 1.62, 0.35, ink)
	disc("CrayonStripe", cf * C(0, -length * 0.36, 0), 1.62, 0.35, ink)
	Build.cone("CrayonTip", cf * C(0, length / 2, 0), 1.15, 1.3, 4, hex, 0.45)
end

-- Block letters, five by seven.
local font: { [string]: { string } } = {
	A = { ".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
	D = { "####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####." },
	F = { "#####", "#....", "#....", "####.", "#....", "#....", "#...." },
	H = { "#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
	L = { "#....", "#....", "#....", "#....", "#....", "#....", "#####" },
	R = { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" },
	W = { "#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#" },
}

-- Giant letters on wooden posts. `ground` gives the height of the hill below each post.
function Props.letters(cf: CFrame, word: string, unit: number, hexes: { string }, ground: (number, number) -> number)
	for i = 1, #word do
		local spot = cf * C((i - (#word + 1) / 2) * unit * 6.1, 0, 0)
		local rows = font[string.sub(word, i, i)]
		local tint = hexes[(i - 1) % #hexes + 1]
		Build.pixels("Letter", spot, rows, unit, { ["#"] = tint }, function()
			return unit * 1.5
		end)
		Build.pixels("LetterBack", spot * C(unit * 0.22, -unit * 0.22, -unit * 0.5), rows, unit, {
			["#"] = ink,
		}, function()
			return unit * 1.2
		end)
		local last = rows[#rows]
		local left, right = string.find(last, "#") or 1, #last
		while string.sub(last, right, right) ~= "#" do
			right -= 1
		end
		for _, column in ipairs(if left == right then { left } else { left, right }) do
			local top = (spot * C((column - 3) * unit, unit * 0.5, -unit * 0.3)).Position
			local low = ground(top.X, top.Z) - 2
			local middle = C(top.X, (top.Y + low) / 2, top.Z)
			disc("LetterPost", middle, unit * 0.6, top.Y - low, "8D5B3A", false, Material.Wood)
		end
	end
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
	local function clear(x: number, z: number): boolean
		if Island.busy(x, z, 5) then
			return false
		end
		-- Nothing tall stands in front of the hall or the hill letters.
		return not (z < -96 and math.abs(x) < 62)
	end
	-- Trees on a loose spiral, so they never line up and never crowd.
	local planted = 0
	for i = 0, 100 do
		local a = i * 2.39996
		local r = 128 + 58 * math.sqrt(i / 100)
		local x, z = math.sin(a) * r, -20 + math.cos(a) * r * 0.94
		local h = Island.height(x, z)
		local letters = z < -120 and math.abs(math.abs(x) - 98) < 50
		if h > -1.2 and clear(x, z) and not letters and planted < 34 then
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
		{ -118, 38 },
		{ 118, 36 },
		{ -96, 70 },
		{ 98, 72 },
		{ -58, 100 },
		{ 58, 102 },
		{ -112, -30 },
		{ 114, -34 },
	}) do
		local tone = greens[i % 3 + 1]
		Props.tree(ground(spot[1], spot[2]), 15 + i % 3 * 2, tone[1], tone[2])
	end
	for i = 0, 11 do
		local a = i * math.pi * 2 / 12 + 0.07
		local r = 116 + (i % 3) * 5
		local x, z = math.sin(a) * r, math.cos(a) * r
		if clear(x, z) then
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
	Props.plane(27, 40, 0, "FF7A59")
	Props.plane(34, 55, 2.2, "5AA9F7")
	Props.plane(41, 47, 4.3, "4FCFAE")
	for i = 0, 7 do
		local a = i * 0.8 + 0.3
		Props.butterfly(V(math.sin(a) * 67, 3 + i % 3, math.cos(a) * 67), crayons[i % 6 + 1], i * 1.7)
	end
end

return Props
