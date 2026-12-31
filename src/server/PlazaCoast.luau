--!strict
-- Reasons to walk the footpaths: a windmill, a pencil lighthouse, and a pier with a sailing boat.
local Build = require(script.Parent.Build)
local Island = require(script.Parent.Island)
local Props = require(script.Parent.PlazaProps)
local Coast = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, ball, blob, animate = Build.part, Build.disc, Build.ball, Build.blob, Build.animate
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac = "5AA9F7", "B48CF2"
local wood = Material.WoodPlanks

-- Its sails are four paint brushes.
local function windmill(x: number, z: number, yaw: number)
	local base = C(x, Island.height(x, z) - 0.4, z) * CFrame.Angles(0, rad(yaw), 0)
	disc("MillBase", base * C(0, 0.6, 0), 19, 1.6, "D9C6A2", true, Material.Limestone)
	for i = 0, 5 do
		disc("Mill", base * C(0, 3.4 + i * 4, 0), 15 - i * 1.25, 4, if i % 2 == 0 then "FFF8E8" else "FBEBCB", true)
	end
	Build.tent("MillRoof", base * C(0, 34.4, 0), 6.6, 7.4, { coral, "E8603F" }, 10)
	ball("MillTip", base * C(0, 34.8, 0), 1.6, gold, Material.Metal)
	part("MillDoor", V(4, 7, 0.6), base * C(0, 4.6, 7.2), "8D5B3A", false, wood)
	disc("MillDoorTop", base * C(0, 8.1, 7.2) * CFrame.Angles(rad(90), 0, 0), 4, 0.6, "8D5B3A", false, wood)
	disc("MillWindow", base * C(0, 16.4, 5.5) * CFrame.Angles(rad(90), 0, 0), 3, 1, "FFE3A3")
	local hub = base * C(0, 24.6, 7.4)
	disc("MillAxle", base * C(0, 24.6, 5.6) * CFrame.Angles(rad(90), 0, 0), 1.4, 5, ink)
	animate(ball("MillHub", hub, 2.8, gold, Material.Metal), "spin", 0, hub)
	for i, hex in ipairs({ coral, gold, mint, sky }) do
		local turn = hub * CFrame.Angles(0, 0, i * math.pi / 2)
		for _, p in ipairs({
			part("Sail", V(0.7, 9, 0.5), turn * C(0, 5, 0), "C98E57"),
			part("Sail", V(2.4, 2, 0.9), turn * C(0, 10.2, 0), "DDE3EE", false, Material.Metal),
			part("Sail", V(2.9, 4.4, 1), turn * C(0, 13.2, 0), hex),
			part("Sail", V(1.9, 1.6, 0.9), turn * C(0, 16, 0), hex),
		}) do
			animate(p, "spin", 0, hub)
		end
	end
	for i = 0, 8 do
		local turn = CFrame.Angles(0, rad(30 + i * 37), 0)
		Props.flower(base * turn * C(0, 0.3, 11.4), ({ coral, gold, lilac })[i % 3 + 1], i)
	end
end

-- A sharpened pencil whose lead is the lamp.
local function lighthouse(x: number, z: number)
	local base = C(x, Island.height(x, z) - 0.5, z)
	disc("LightBase", base * C(0, 0.8, 0), 20, 2, "D9C6A2", true, Material.Limestone)
	disc("Eraser", base * C(0, 3.2, 0), 11, 3, "FF9FB2", true)
	disc("Ferrule", base * C(0, 5.8, 0), 11.4, 2.4, "FFD36B", true, Material.Metal)
	for i = 0, 5 do
		disc("LightBody", base * C(0, 9.2 + i * 4.4, 0), 10.4, 4.4, if i % 2 == 0 then gold else "FFFFFF", true)
	end
	Build.ring("LightDeck", base * C(0, 33.4, 0), 5, 2, 0.8, 16, { ink }, true)
	Build.ring("LightRail", base * C(0, 35.4, 0), 6.6, 0.3, 0.4, 16, { paper }, true)
	Build.cone("LightWood", base * C(0, 34, 0), 10, 8, 7, "F0CC98", 4)
	local lamp = disc("LightLamp", base * C(0, 43.4, 0), 3.8, 3, "FFE9A6", false, Material.Neon)
	Build.cone("LightLead", base * C(0, 44.9, 0), 3.8, 3.4, 4, ink, 0.6)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFE3A0")
	glow.Range = 60
	glow.Brightness = 2
	glow.Parent = lamp
	-- Two soft beams sweep around the lamp.
	local pivot = base * C(0, 43.4, 0)
	for _, side in ipairs({ -1, 1 }) do
		local beam = part("LightBeam", V(44, 2.4, 2.4), pivot * C(side * 24, 0, 0), "FFF3C9", false, Material.Neon)
		beam.Transparency = 0.78
		beam.CastShadow = false
		beam.CanQuery = false
		animate(beam, "turn", 0, pivot)
	end
	part("LightDoor", V(4, 7, 0.8), base * C(0, 5.2, 5.5), ink)
end

local function boat(base: CFrame)
	local pieces: { BasePart } = {
		blob("Hull", base * C(0, 0.4, 0), V(8, 6, 20), "FFF8E8"),
		blob("HullStripe", base * C(0, 0.8, 0), V(8.3, 2.2, 20.4), coral),
		part("Deck", V(6, 0.5, 14), base * C(0, 2.4, 0), "C48A58", false, wood),
		disc("Mast", base * C(0, 12, 1), 0.6, 20, "FFF4DA"),
		disc("Boom", base * C(0, 4.8, -3.6) * CFrame.Angles(rad(90), 0, 0), 0.4, 9.6, "FFF4DA"),
		ball("MastTip", base * C(0, 22.2, 1), 1, gold),
		part("Pennant", V(0.1, 1, 2.6), base * C(0, 21, -0.4), coral),
	}
	-- The sail is a sheet of paper split into the two halves of a drawing.
	table.insert(pieces, Build.wedge("Sail", V(0.2, 14.4, 8), base * C(0, 12.6, -3.4), "FF9A52"))
	table.insert(
		pieces,
		Build.wedge("Sail", V(0.2, 12, 6), base * C(0, 11, 4.4) * CFrame.Angles(0, math.pi, 0), "76B4FF")
	)
	for _, p in ipairs(pieces) do
		animate(p, "bob", 0)
	end
end

local function pier()
	local top = -0.2
	for i = 0, 17 do
		local tint = if i % 2 == 0 then "C48A58" else "B57B4E"
		part("Plank", V(11, 0.6, 3), C(0, top - 0.3, 140 + i * 3), tint, true, wood)
	end
	part("PierHead", V(30, 0.6, 14), C(0, top - 0.3, 200), "C48A58", true, wood)
	for i = 0, 5 do
		for _, side in ipairs({ -1, 1 }) do
			local z = 146 + i * 9
			Build.pencil(C(side * 5.8, -12, z), ({ coral, gold, mint, sky, lilac, "FF8FB8" })[i + 1], 1.4, 14.6)
		end
	end
	for _, x in ipairs({ -14, 14 }) do
		for _, z in ipairs({ 194, 206 }) do
			disc("PierPost", C(x, -5, z), 1.2, 12, "8D5B3A", true, Material.Wood)
		end
		Props.lamp(C(x * 0.9, top, 205), if x < 0 then coral else sky)
	end
	Props.bench(C(-7, top, 204) * CFrame.Angles(0, math.pi, 0), "F28C6C")
	Props.bench(C(7, top, 204) * CFrame.Angles(0, math.pi, 0), "8FA8F0")
	Props.bucket(C(0, top, 205), gold, 2.4)
	boat(C(26, -4.6, 184) * CFrame.Angles(0, rad(-24), 0))
	-- Welcome arch where the path leaves the plaza.
	for _, side in ipairs({ -1, 1 }) do
		Build.pencil(C(side * 11, -0.8, 127), if side < 0 then coral else sky, 2, 11)
	end
end

function Coast.build()
	windmill(-150, 98, 118)
	lighthouse(152, 80)
	pier()
end

return Coast
