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

-- A painted path: a wet edge, a lighter middle and a few drops beside it.
function Art.road(points: { Vector3 }, hex: string, edge: string)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local cf = CFrame.lookAt((a + b) / 2, b)
		local long = (b - a).Magnitude
		-- The width wavers a little, as it does by hand.
		local wide = 5.6 + math.sin(i * 1.7) * 0.35
		part("Road", V(wide, 0.08, long + 0.7), cf * C(0, 0.045, 0), edge)
		part("Road", V(wide - 0.9, 0.08, long + 0.5), cf * C(math.sin(i * 0.9) * 0.12, 0.08, 0), hex)
		if i % 4 == 2 then
			local out = if i % 8 == 2 then 1 else -1
			disc("RoadDrop", cf * C(out * (wide / 2 + 1.1), 0.05, 0), 1.1, 0.08, edge)
			disc("RoadDrop", cf * C(out * (wide / 2 + 2.1), 0.05, 0.9), 0.55, 0.08, edge)
		end
	end
end

-- Crayon lines on the ground. Points are in studs around cf.
local function line(cf: CFrame, points: { { number } }, hex: string, wide: number)
	for i = 1, #points - 1 do
		local a = V(points[i][1], 0.09, points[i][2])
		local b = V(points[i + 1][1], 0.09, points[i + 1][2])
		local spot = CFrame.lookAt((a + b) / 2, b)
		part("Crayon", V(wide, 0.08, (b - a).Magnitude + wide * 0.6), cf * spot, hex)
	end
end

local function star(cf: CFrame, hex: string, size: number)
	local points = {}
	for i = 0, 10 do
		local a = i * math.pi / 5
		local r = if i % 2 == 0 then size else size * 0.45
		points[i + 1] = { math.sin(a) * r, -math.cos(a) * r }
	end
	line(cf, points, hex, size * 0.13)
end

local function curl(cf: CFrame, hex: string, size: number)
	local points = {}
	for i = 0, 17 do
		local a, r = i * 0.75, size * (i + 1) / 18
		points[i + 1] = { math.sin(a) * r, -math.cos(a) * r }
	end
	line(cf, points, hex, size * 0.12)
end

local function sun(cf: CFrame, hex: string, size: number)
	local points = {}
	for i = 0, 10 do
		local a = i * math.pi / 5
		points[i + 1] = { math.sin(a) * size * 0.5, -math.cos(a) * size * 0.5 }
		if i > 0 then
			local x, z = math.sin(a), -math.cos(a)
			line(cf, { { x * size * 0.72, z * size * 0.72 }, { x * size, z * size } }, hex, size * 0.1)
		end
	end
	line(cf, points, hex, size * 0.1)
end

-- Two players, one heart: each half has its own colour.
local function heart(cf: CFrame, size: number)
	for _, side in ipairs({ -1, 1 }) do
		local points = {}
		for i = 0, 11 do
			local a = i * math.pi / 11
			local x = 16 * math.sin(a) ^ 3
			local y = 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)
			points[i + 1] = { side * (x / 16 * size + 0.12), -y / 16 * size }
		end
		line(cf, points, if side < 0 then "FF9A52" else "76B4FF", size * 0.15)
	end
end

-- A tin of watercolours with its lid propped open behind the pans.
local function tin(cf: CFrame, width: number)
	local w, d = width, width * 0.52
	part("Tin", V(w, 1.6, d), cf * C(0, 0.8, 0), ink, true)
	part("TinTray", V(w - 0.8, 0.2, d - 0.8), cf * C(0, 1.62, 0), "FFFFFF", true)
	for i = 0, 9 do
		local col, row = i % 5, i // 5
		local tint = ({ coral, "FF9A52", gold, "B7E27A", mint, sky, "5C7CF0", lilac, pink, "8D5B3A" })[i + 1]
		local cell = (w - 1.6) / 5
		local spot = cf * C((col - 2) * cell, 1.76, (row - 0.5) * (d - 1.4) / 2)
		part("Pan", V(cell - 0.5, 0.3, (d - 2) / 2 - 0.2), spot, "D5DBE8")
		part("PanPaint", V(cell - 1, 0.34, (d - 2) / 2 - 0.7), spot * C(0, 0.06, 0), tint)
		-- A used pan shows a dent of wet paint.
		blob("PanShine", spot * C(-cell * 0.12, 0.22, 0.1), V(cell * 0.4, 0.16, d * 0.13), "FFFFFF").Transparency = 0.55
	end
	local lid = cf * C(0, 1.5, -d / 2) * CFrame.Angles(rad(-18), 0, 0)
	part("TinLid", V(w, d, 0.6), lid * C(0, d / 2, -0.3), ink, true)
	part("TinTray", V(w - 0.8, d - 0.8, 0.2), lid * C(0, d / 2, 0.05), "FFFFFF")
	for i, tint in ipairs({ pink, sky, gold }) do
		local spot = lid * C((i - 2) * w * 0.3, d * 0.5, 0.18)
		blob("Mix", spot, V(w * 0.24, d * 0.52, 0.16), tint)
		blob("Mix", spot * C(w * 0.05, -d * 0.1, 0.04), V(w * 0.12, d * 0.24, 0.16), crayons[i * 2])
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

-- A brush as long as a bridge, touching the rainbow it has just painted. `tip` points along the handle.
local function skyBrush(tip: CFrame, size: number)
	local colours = { "FF7A6B", "FFB457", "FFE169", "7FD88F", "6FB6F7", "B493F3" }
	for i, hex in ipairs(colours) do
		local x = (i - 3.5) * size * 0.17
		local tall = size * (1.7 - math.abs(i - 3.5) * 0.12)
		blob("SkyBrush", tip * C(x, size * 0.75, 0), V(size * 0.3, tall, size * 0.42), hex)
	end
	part(
		"SkyBrush",
		V(size * 1.16, size * 0.9, size * 0.5),
		tip * C(0, size * 1.75, 0),
		"D5DBE8",
		false,
		Material.Metal
	)
	part("SkyBrush", V(size * 1.22, size * 0.14, size * 0.56), tip * C(0, size * 1.95, 0), "AEB7CA")
	part("SkyBrush", V(size * 0.9, size * 0.5, size * 0.44), tip * C(0, size * 2.4, 0), coral)
	disc("SkyBrush", tip * C(0, size * 3.7, 0), size * 0.5, size * 2.4, coral)
	disc("SkyBrush", tip * C(0, size * 4.7, 0), size * 0.54, size * 0.24, gold)
	ball("SkyBrush", tip * C(0, size * 4.95, 0), size * 0.5, coral)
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
	tin(at(-50, 1, 54), 11)
	-- Crayon doodles on the squared paper. The heart in the middle is drawn by two people.
	heart(at(0, 36.6), 3.1)
	star(at(-12.5, 47, 12), gold, 2.3)
	sun(at(13, 47.5), "FF9A52", 2.6)
	curl(at(13.5, 58.5), sky, 2.4)
	star(at(-10, 59, -14), pink, 1.8)
	curl(at(-38, 27), lilac, 2.4)
	star(at(39, 26, 20), coral, 2.2)
	sun(at(44, 9), gold, 2.4)
	-- Above HALF, where the rainbow shows between the hall and the hill.
	skyBrush(C(-54, 111, -203) * CFrame.Angles(0, 0, rad(62)), 13)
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
