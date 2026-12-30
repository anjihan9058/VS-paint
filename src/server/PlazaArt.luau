--!strict
-- Giant art supplies around the rim of the plaza. They stay off the routes to the portals and the hall.
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Art = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, ball, blob, at = Build.part, Build.disc, Build.ball, Build.blob, Build.at
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"
local crayons = { coral, gold, mint, sky, lilac, pink }

-- A wet stroke with dry bristle marks at its end. It runs from cf towards -Z.
local function stroke(cf: CFrame, hex: string, light: string, width: number, length: number)
	part("Stroke", V(width, 0.08, length), cf * C(0, 0.17, -length / 2), hex)
	disc("Stroke", cf * C(0, 0.17, 0), width, 0.08, hex)
	for i = -2, 2 do
		local wide = width / 5
		local long = width * (0.5 + ((i * 7 + 14) % 5) * 0.22)
		local spot = cf * C(i * wide, 0.17, -length - long / 2 + 0.1)
		part("Stroke", V(wide * 0.86, 0.08, long), spot, hex)
		disc("Stroke", spot * C(0, 0, -long / 2), wide * 0.86, 0.08, hex)
	end
	for i = -1, 1, 2 do
		part("StrokeShine", V(width * 0.07, 0.08, length * 0.7), cf * C(i * width * 0.24, 0.2, -length * 0.52), light)
	end
end

-- A brush lying on its side. The bristles end at cf and the handle runs towards +Z.
local function brush(cf: CFrame, hex: string, wood: string, size: number)
	local lie = cf * C(0, size * 0.52, 0) * CFrame.Angles(rad(80), 0, 0)
	local function along(y: number): CFrame
		return lie * C(0, y * size, 0)
	end
	blob("BrushHair", along(1.15), V(size * 0.98, size * 2.3, size * 0.98), hex)
	disc("BrushHair", along(1.75), size, size * 0.6, "F4E2C0")
	disc("BrushCollar", along(2.6), size * 0.94, size * 1.3, "D5DBE8", true, Material.Metal)
	disc("BrushCollar", along(2.2), size * 1.02, size * 0.16, "AEB7CA", false, Material.Metal)
	disc("BrushCollar", along(3), size * 1.02, size * 0.16, "AEB7CA", false, Material.Metal)
	disc("BrushHandle", along(4.3), size * 0.8, size * 2.2, wood, true)
	disc("BrushHandle", along(6.6), size * 0.62, size * 2.6, wood, true)
	ball("BrushHandle", along(7.9), size * 0.62, wood)
	disc("BrushBand", along(5.2), size * 0.84, size * 0.3, gold)
end

-- A bucket knocked over. Its opening faces -Z and paint runs out of it.
local function spill(cf: CFrame, hex: string, size: number)
	local lie = cf * C(0, size * 0.5, 0) * CFrame.Angles(rad(-90), 0, 0)
	disc("Bucket", lie * C(0, -size * 0.1, 0), size, size, "E9EDF5", true, Material.Metal)
	disc("BucketRim", lie * C(0, size * 0.4, 0), size * 1.08, size * 0.1, "C4CBDA", false, Material.Metal)
	disc("BucketTag", lie * C(0, -size * 0.14, 0), size * 1.02, size * 0.4, hex)
	disc("Paint", lie * C(0, size * 0.44, 0), size * 0.9, size * 0.06, hex)
	blob("Paint", cf * C(0, size * 0.12, -size * 0.55), V(size * 0.8, size * 0.42, size * 0.7), hex)
	Props.splat(cf * C(0, 0, -size * 1.25), hex, size * 1.45)
end

-- A tube of paint with a curl squeezed out towards -Z.
local function tube(cf: CFrame, hex: string, light: string, size: number)
	local lie = cf * C(0, size * 0.5, 0) * CFrame.Angles(rad(-90), 0, 0)
	disc("TubeCap", lie * C(0, size * 1.5, 0), size * 0.5, size * 0.4, ink, true)
	disc("Tube", lie * C(0, size * 1.2, 0), size * 0.82, size * 0.24, "D5DBE8", true, Material.Metal)
	disc("Tube", lie * C(0, size * 0.55, 0), size, size * 1.1, "F6F8FC", true)
	disc("TubeLabel", lie * C(0, size * 0.5, 0), size * 1.03, size * 0.62, hex)
	part("Tube", V(size * 1.06, size * 0.62, size * 1.1), cf * C(0, size * 0.36, size * 0.5), "F6F8FC", true)
	part("TubeFold", V(size * 1.2, size * 0.24, size * 0.34), cf * C(0, size * 0.2, size * 1.1), hex, true)
	for i = 0, 6 do
		local bend = math.sin(i * 1.15) * size * 0.34
		local dab = blob(
			"PaintCurl",
			cf * C(bend, size * 0.16, -size * (1.8 + i * 0.27)),
			V(size * 0.52, size * 0.4, size * 0.5),
			if i % 3 == 1 then light else hex
		)
		dab.CastShadow = false
	end
end

-- A mug of tools, tall enough to find the plaza by.
local function mug(cf: CFrame, hex: string, size: number)
	disc("Mug", cf * C(0, size * 0.55, 0), size, size * 1.1, hex, true)
	disc("MugRim", cf * C(0, size * 1.1, 0), size * 1.07, size * 0.1, paper, false)
	disc("MugInk", cf * C(0, size * 1.13, 0), size * 0.92, size * 0.1, ink)
	disc("MugBand", cf * C(0, size * 0.3, 0), size * 1.02, size * 0.16, paper)
	for i, lean in ipairs({ { -14, 8, 1.5 }, { 13, 12, 1.25 }, { 2, -15, 1.7 }, { -4, 17, 1.15 } }) do
		local hold = cf
			* C(math.sin(-rad(lean[2])) * size * 0.4, size * 0.5, math.sin(rad(lean[1])) * size * 0.4)
			* CFrame.Angles(rad(lean[1]), 0, -rad(lean[2]))
		local tint = crayons[(i * 2 + #hex) % 6 + 1]
		if i == 3 then
			-- One brush, bristles up.
			disc("BrushHandle", hold * C(0, size * 0.6, 0), size * 0.16, size * 1.5, "C48A58")
			disc("BrushCollar", hold * C(0, size * 1.45, 0), size * 0.22, size * 0.3, "D5DBE8", false, Material.Metal)
			blob("BrushHair", hold * C(0, size * 1.78, 0), V(size * 0.3, size * 0.62, size * 0.3), coral)
		elseif i == 4 then
			local ruler = hold * CFrame.Angles(0, rad(30), 0)
			part("Ruler", V(size * 0.3, size * 1.9, size * 0.05), ruler * C(0, size * 0.55, 0), gold)
			for k = 0, 4 do
				local mark = ruler * C(-size * 0.08, size * (0.75 + k * 0.17), size * 0.03)
				part("RulerMark", V(size * 0.12, size * 0.025, size * 0.02), mark, ink)
			end
		else
			Build.pencil(hold, tint, size * 0.2, size * lean[3])
		end
	end
end

-- Children's drawings: a few flat shapes on a sheet. x and y run from -1 to 1.
type Shape = { string | number }
local drawings: { { Shape } } = {
	-- Sun over a hill
	{
		{ "b", 0.45, 0.45, 0.6, 0.6, gold },
		{ "b", -0.2, -0.7, 1.9, 0.8, mint },
		{ "p", -0.4, -0.1, 0.1, 0.5, "8D5B3A" },
		{ "b", -0.4, 0.25, 0.6, 0.6, "5CB56A" },
	},
	-- House
	{
		{ "p", 0, -0.35, 1, 0.8, pink },
		{ "d", 0, 0.12, 0.72, 0.72, coral },
		{ "p", 0, -0.5, 0.26, 0.5, ink },
		{ "b", 0.62, 0.62, 0.36, 0.36, gold },
	},
	-- Flower
	{
		{ "p", 0, -0.45, 0.1, 0.9, "5CB56A" },
		{ "b", 0, 0.62, 0.5, 0.5, lilac },
		{ "b", -0.34, 0.22, 0.5, 0.5, lilac },
		{ "b", 0.34, 0.22, 0.5, 0.5, lilac },
		{ "b", 0, 0.3, 0.4, 0.4, gold },
	},
	-- Fish
	{
		{ "b", -0.12, 0, 1.2, 0.8, sky },
		{ "d", 0.62, 0, 0.5, 0.5, coral },
		{ "b", -0.42, 0.12, 0.16, 0.16, ink },
		{ "b", -0.7, 0.62, 0.18, 0.18, sky },
	},
	-- Cat in two halves
	{
		{ "p", -0.3, -0.1, 0.6, 0.9, "FF9A52" },
		{ "p", 0.3, -0.1, 0.6, 0.9, "76B4FF" },
		{ "d", -0.4, 0.38, 0.36, 0.36, "FF9A52" },
		{ "d", 0.4, 0.38, 0.36, 0.36, "76B4FF" },
		{ "b", -0.28, 0, 0.16, 0.24, ink },
		{ "b", 0.28, 0, 0.16, 0.24, ink },
	},
	-- Heart
	{
		{ "b", -0.27, 0.2, 0.72, 0.72, coral },
		{ "b", 0.27, 0.2, 0.72, 0.72, coral },
		{ "d", 0, -0.08, 0.7, 0.7, coral },
	},
}

function Art.sheet(cf: CFrame, index: number, size: number)
	local half = size / 2
	part("Sheet", V(size, size, 0.12), cf, "FFFFFF")
	for i, shape in ipairs(drawings[(index - 1) % #drawings + 1]) do
		local kind, x, y = shape[1], shape[2] :: number, shape[3] :: number
		local spot = cf * C(x * half * 0.86, y * half * 0.86, 0.07 + i * 0.012)
		local wide, high = (shape[4] :: number) * half * 0.86, (shape[5] :: number) * half * 0.86
		local hex = shape[6] :: string
		local mark: Part
		if kind == "b" then
			mark = blob("Doodle", spot, V(wide, high, 0.08), hex)
		else
			local turn = if kind == "d" then CFrame.Angles(0, 0, rad(45)) else C(0, 0, 0)
			mark = part("Doodle", V(wide, high, 0.06), spot * turn, hex)
		end
		mark.CastShadow = false
	end
end

-- Finished pictures pegged to a line between neighbouring lamps.
function Art.gallery(points: { Vector3 }, first: number)
	for i = 1, #points - 1 do
		local a, b = points[i] - V(0, 3.4, 0), points[i + 1] - V(0, 3.4, 0)
		local wire = Build.rod("Line", a, b, 0.1, ink)
		wire.CastShadow = false
		for k = 1, 2 do
			local spot = a:Lerp(b, k / 3)
			-- The drawn side faces the fountain.
			local face = CFrame.lookAt(spot, V(spot.X * 2, spot.Y, spot.Z * 2))
			local tilt = CFrame.Angles(0, 0, rad(if (i + k) % 2 == 0 then 4 else -5))
			Art.sheet(face * tilt * C(0, -1.85, 0), first + i * 2 + k, 3.4)
			part("Peg", V(0.26, 0.7, 0.36), face * C(0, -0.1, 0), crayons[(i * 2 + k) % 6 + 1])
		end
	end
end

function Art.build()
	-- Both sides of the arrival mat: a brush that has just finished a stroke, and a bucket that fell over.
	stroke(at(-22.5, 55, -75), sky, "A9D4FF", 3.4, 8.4)
	brush(at(-22, 54.4, -30), sky, coral, 2.4)
	spill(at(27, 57, 80), lilac, 5.4)
	tube(at(38, 42, 45), mint, "B9F3E3", 3)
	-- Props.landscape leaves the lawn around these two clear.
	mug(at(-55, 62, 20) * C(0, -0.8, 0), sky, 9)
	mug(at(55, 62, -20) * C(0, -0.8, 0), pink, 9)
	-- Colour pencils stand along the kerb, except at the footpaths and the buildings.
	for i = 0, 35 do
		local degree = i * 10 + 5
		local side = math.min(degree, 360 - degree)
		if side > 13 and side < 72 and math.abs(side - 60) > 7 then
			local a = rad(degree)
			local tint = crayons[i % 6 + 1]
			Build.pencil(at(math.sin(a) * 63.6, math.cos(a) * 63.6), tint, 1.3, 2.6 + (i % 3) * 0.7)
		end
	end
end

return Art
