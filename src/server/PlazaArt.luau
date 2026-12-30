--!strict
-- Giant art supplies around the rim of the plaza. They stay off the routes to the portals and the hall.
local Build = require(script.Parent.Build)
local Island = require(script.Parent.Island)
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

-- A wide road of paint on the lawn: a darker edge and a plain middle.
function Art.road(road: any, hex: string, edge: string, level: number)
	local steps = if #road.points > 2 then 9 else 1
	local width = road.width
	for i = 1, steps do
		local a, b = Island.along(road, (i - 1) / steps), Island.along(road, i / steps)
		local cf = CFrame.lookAt((a + b) / 2, b)
		local long = (b - a).Magnitude
		part("RoadEdge", V(width + 2.2, 1, long), cf * C(0, -0.74 + level, 0), edge, true)
		part("Road", V(width, 1, long), cf * C(0, -0.6 + level, 0), hex, true)
		if i > 1 then
			disc("RoadEdge", C(a) * C(0, -0.74 + level, 0), width + 2.2, 1, edge, true)
			disc("Road", C(a) * C(0, -0.6 + level, 0), width, 1, hex, true)
		end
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
	local lie = cf * C(0, size * 0.52, 0) * CFrame.Angles(rad(84), 0, 0)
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

-- Wax crayons standing in the grass, tall enough to steer by.
local function crayonGroup(x: number, z: number, hexes: { string })
	for i, hex in ipairs(hexes) do
		local lean = CFrame.Angles(rad((i % 2) * 8 - 4), 0, rad((i - 2) * -9))
		local base = at(x + (i - 2) * 6, z + (i % 2) * 3) * lean
		Build.enlarge(base, 3.2, function()
			Props.crayon(base * C(0, 2.6, 0), hex, 6.4 - (i % 2) * 1.2)
		end)
	end
end

function Art.build()
	-- One big thing in each place, and open lawn between them.
	stroke(at(-29, 85, -70), sky, "A9D4FF", 5.4, 7)
	brush(at(-29, 85, -70) * C(0, 0, -2), sky, coral, 4.6)
	spill(at(33, 82, 104), lilac, 7.4)
	tube(at(64, 74, 118), mint, "B9F3E3", 6)
	tin(at(-112, 58, 62), 18)
	crayonGroup(-62, 74, { coral, gold, pink })
	crayonGroup(112, 36, { mint, sky, lilac })
	mug(at(-128, 14, 70) * C(0, -0.8, 0), gold, 12)
	-- Above HALF, where the rainbow shows between the hall and the hill.
	skyBrush(C(-50, 124, -210) * CFrame.Angles(0, 0, rad(62)), 13)
end

return Art
