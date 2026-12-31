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
local gold, coral = "FFC845", "FF7A59"
local sky, pink = "5AA9F7", "FF8FB8"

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

-- A brush standing in its tin, handle up.
local function tin(base: CFrame, hex: string, size: number, lean: number)
	Props.bucket(base, hex, size)
	local from = base * C(size * 0.12, size * 0.5, 0) * CFrame.Angles(0, 0, rad(lean))
	disc("BrushHandle", from * C(0, size * 0.85, 0), size * 0.17, size * 1.3, "F2B66D", true)
	ball("BrushHandle", from * C(0, size * 1.5, 0), size * 0.17, "F2B66D")
	disc("BrushBand", from * C(0, size * 1.2, 0), size * 0.19, size * 0.08, hex)
	disc("BrushCollar", from * C(0, size * 0.42, 0), size * 0.22, size * 0.3, "D5DBE8", false, Material.Metal)
end

-- A crayon lying on the ground along X.
local function lying(base: CFrame, hex: string, size: number)
	Build.enlarge(base, size, function()
		Props.crayon(base * C(0, 0.8, 0) * CFrame.Angles(0, 0, rad(90)), hex, 6)
	end)
end

-- A two-colour eraser in a paper sleeve, with rounded ends.
local function eraser(base: CFrame, size: number)
	local function box(name: string, x: number, wide: number, grow: number, hex: string)
		part(name, V(wide * size, 0.72 * size * grow, size * grow), base * C(x * size, 0.38 * size, 0), hex, true)
	end
	box("Eraser", -0.75, 0.7, 1, "FF8FB8")
	box("Eraser", 0.75, 0.7, 1, "FFFFFF")
	for _, side in ipairs({ -1, 1 }) do
		local round = base * C(side * 1.1 * size, 0.38 * size, 0) * CFrame.Angles(rad(90), 0, 0)
		disc("Eraser", round, 0.72 * size, size, if side < 0 then "FF8FB8" else "FFFFFF", true)
	end
	box("EraserSleeve", 0, 1.1, 1.06, "4FA5F7")
	box("EraserStripe", 0, 0.24, 1.08, "FFFFFF")
end

-- A painter's palette leaning back on its own peg, with six paints.
local function palette(base: CFrame, size: number)
	local face = base * C(0, size * 0.4, 0) * CFrame.Angles(rad(52), 0, 0)
	Build.rod(
		"PalettePeg",
		(base * C(0, 0, -size * 0.62)).Position,
		(face * C(0, 0, -size * 0.1)).Position,
		size * 0.07,
		"9A6545",
		true
	)
	blob("Palette", face, V(size * 1.5, size * 0.12, size * 1.05), "E8B06A")
	blob(
		"PaletteHole",
		face * C(size * 0.42, size * 0.02, size * 0.2),
		V(size * 0.24, size * 0.12, size * 0.18),
		"7A5038"
	)
	for i, hex in ipairs({ "FF6B57", "FFBF1F", "4FCFAE", "3D9BFF", "A46BF5", "FF6FAE" }) do
		local a = rad(150 + i * 34)
		local spot = face * C(math.cos(a) * size * 0.52, size * 0.05, math.sin(a) * size * 0.33)
		blob("PaletteDab", spot, V(size * 0.25, size * 0.13, size * 0.2), hex)
	end
end

-- Each group is a few big tools of one kind of work. They stand on or behind the kerb, so the middle stays open.
function Art.build()
	-- In view on arrival, below the signs of the two houses.
	tin(at(-74, 15, 20), coral, 8, -16)
	lying(at(-77, 36, 62), gold, 1.5)
	tin(at(74, 15, -20), sky, 8, 16)
	eraser(at(77, 36, -58), 4.4)
	-- Tall ones behind them, to steer by.
	crayonGroup(-150, 33, { coral, gold, pink })
	Props.bucket(at(104, 52, -50) * C(0, -0.6, 0), pink, 12)
	Build.pencil(at(115, 44) * C(0, -0.6, 0) * CFrame.Angles(0, 0, rad(-7)), gold, 3.6, 19)
	Build.pencil(at(110, 39) * C(0, -0.6, 0) * CFrame.Angles(0, 0, rad(5)), "4FCFAE", 3.6, 15)
	-- Beside and behind the arrival mat.
	stroke(at(-40, 104, -32), "3D9BFF", "A9D4FF", 5.4, 6)
	brush(at(-40, 104, -32) * C(0, 0, -2), "3D9BFF", coral, 5)
	palette(at(51, 118, 205) * C(0, -0.4, 0), 15)
end

return Art
