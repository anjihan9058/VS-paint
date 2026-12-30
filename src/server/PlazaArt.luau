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

function Art.build()
	-- A few big things around the edge, each on its own.
	stroke(at(-27, 78, -32), sky, "A9D4FF", 4.6, 6)
	brush(at(-27, 78, -32) * C(0, 0, -2), sky, coral, 4)
	crayonGroup(-104, 32, { coral, gold, pink })
	Props.bucket(at(103, 34, -50) * C(0, -0.6, 0), sky, 11)
	Props.bucket(at(113, 41, -50) * C(0, -0.6, 0), pink, 9)
end

return Art
