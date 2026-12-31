--!strict
-- The dressing of the Hall of Fame's inside and of the round gallery: wallpaper, tiles, curtains, awnings, lights,
-- plants and paint. Nothing here is walked on or clicked, so any of it can go without touching how the rooms work.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Layout = require(Shared.ExhibitLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Decor = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, ball = Build.part, Build.disc, Build.ball
local gold, coral, mint, sky, lilac, pink = "FFC845", "FF7A59", "4FCFAE", "5AA9F7", "B48CF2", "FF8FB8"
local velvet, crimson, cream = "B8324E", "D23F5B", "FFF8E8"
local rainbow = { coral, gold, mint, sky, lilac }
local ground, upper = Layout.ground, Layout.upper
local back = -105.3

-- Decoration never throws a shadow. On phones the shadow pass costs more than the parts.
local function light(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- A paint tin with a round shrub in it.
local function plant(base: CFrame, hex: string, size: number)
	disc("PlantTin", base * C(0, size * 0.45, 0), size, size * 0.9, hex, true)
	light(disc("PlantRim", base * C(0, size * 0.9, 0), size * 1.12, size * 0.14, cream))
	for _, spot in ipairs({
		{ 0, 1.62, 0, 1.5 },
		{ 0.42, 1.25, 0.2, 1 },
		{ -0.4, 1.2, 0.3, 0.95 },
		{ 0.05, 2.2, -0.1, 1 },
	}) do
		local leaf = if spot[4] > 1.2 then "58B368" else "74C96F"
		light(ball("PlantLeaf", base * C(spot[1] * size, spot[2] * size, spot[3] * size), spot[4] * size, leaf))
	end
	for i, hue in ipairs({ pink, gold, cream }) do
		local turn = base * C(0, size * 1.75, 0) * CFrame.Angles(0, rad(i * 105), 0)
		light(ball("PlantBloom", turn * C(0, (i - 2) * size * 0.3, size * 0.7), size * 0.32, hue))
	end
end

-- A gold plate with coloured drops of paint that glow.
local function chandelier(top: CFrame)
	light(disc("LampCord", top * C(0, -0.9, 0), 0.2, 1.8, gold, false, Material.Metal))
	light(disc("LampPlate", top * C(0, -1.9, 0), 5.4, 0.3, gold, false, Material.Metal))
	light(ball("LampHeart", top * C(0, -2.4, 0), 1.7, "FFE3A3", Material.Neon))
	for i = 0, 5 do
		local spot = top * CFrame.Angles(0, i * math.pi / 3, 0) * C(0, -2.4, 2.2)
		light(ball("LampDrop", spot, 0.95, ({ coral, gold, mint, sky, lilac, pink })[i + 1]))
	end
end

-- Hall ------------------------------------------------------------------------------------------------

local function wallpaper()
	-- Broad stripes, a shade lighter than the wall, with small stars between them.
	for i = -4, 4 do
		if i ~= 0 then
			light(part("WallStripe", V(4, 28.8, 0.1), C(i * 8.2, 22.6, back + 0.06), "3B3769"))
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		light(part("SideWallPaint", V(0.1, 15.6, 27.6), C(side * 36.66, upper + 7.8, -92), "3B3769"))
		light(part("SideWallRail", V(0.3, 0.5, 27.6), C(side * 36.6, upper + 1.6, -92), gold, false, Material.Metal))
		light(part("SideWallFoot", V(0.2, 1.6, 27.6), C(side * 36.62, upper + 0.8, -92), cream))
		light(part("WallFoot", V(22, 0.5, 0.3), C(side * 18, ground + 0.25, back + 0.15), gold, false, Material.Metal))
	end
end

local function tiles()
	for _, side in ipairs({ -1, 1 }) do
		for row = 0, 4 do
			for col = 0, 3 do
				if (row + col) % 2 == 0 then
					local spot = C(side * (9.8 + col * 5.2), ground + 0.03, -78.6 - row * 5.2)
					light(part("FloorTile", V(5.2, 0.08, 5.2), spot, "FFD9A8"))
				end
				if col < 3 and (row + col) % 2 == 1 then
					local spot = C(side * (13 + col * 5.2), upper + 0.01, -80.4 - row * 5.2)
					light(part("FloorTile", V(5.2, 0.06, 5.2), spot, "FFD9A8"))
				end
			end
		end
	end
end

-- Stripes of paint run down the side of each stair.
local function slopes(edge: number, foot: number, head: number)
	local rise = upper - ground
	for _, side in ipairs({ -1, 1 }) do
		for i, hex in ipairs(rainbow) do
			local drop = i * 1.75
			local from = V(side * (edge - 0.08), ground - 0.6, foot - (drop - 0.6) * (foot - head) / rise)
			local to = V(side * (edge - 0.08), upper - drop, head + 0.3)
			light(Build.bar("StairPaint", from, to, 0.12, 1.15, hex))
		end
	end
end

-- Red velvet on both sides of the most recommended drawing, with a pelmet over it.
local function curtains()
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			local hex = if i % 2 == 0 then velvet else crimson
			local fold =
				disc("Curtain", C(side * (10 + i * 0.95), 29, back + 0.7), 1.15, 14.4, hex, false, Material.Fabric)
			light(fold)
		end
		light(part("CurtainTie", V(3.3, 0.6, 1.4), C(side * 10.95, 26.4, back + 0.75), gold, false, Material.Metal))
		light(ball("CurtainKnot", C(side * 10.95, 26.1, back + 1.6), 0.9, gold, Material.Metal))
	end
	for i = 0, 6 do
		local hex = if i % 2 == 0 then crimson else velvet
		local spot = C((i - 3) * 3.5, 36.2, back + 1.05)
		light(disc("Pelmet", spot * CFrame.Angles(rad(90), 0, 0), 3.7, 0.5, hex, false, Material.Fabric))
	end
	light(part("PelmetRod", V(25.6, 0.5, 0.9), C(0, 36.8, back + 1.2), gold, false, Material.Metal))
end

function Decor.hall(edge: number, foot: number, head: number)
	wallpaper()
	tiles()
	slopes(edge, foot, head)
	curtains()
	for _, side in ipairs({ -1, 1 }) do
		chandelier(C(side * 19.2, 37, -91))
		plant(C(side * 6.9, ground, back + 2), if side < 0 then mint else pink, 1.7)
		plant(C(side * 34.6, upper, back + 2.2), if side < 0 then coral else sky, 2)
		plant(C(side * 25.6, upper, -78.4), if side < 0 then gold else lilac, 1.7)
	end
end

-- Corner knobs and a picture light. `cf` is the middle of the picture, like in PlazaGallery.
function Decor.frame(cf: CFrame, w: number, h: number)
	for _, x in ipairs({ -1, 1 }) do
		for _, y in ipairs({ -1, 1 }) do
			local spot = cf * C(x * (w / 2 + 0.35), y * (h / 2 + 0.35), 0.1)
			light(ball("ArtKnob", spot, 0.95, "FFE08A", Material.Metal))
		end
	end
	light(part("ArtLamp", V(w * 0.42, 0.32, 0.5), cf * C(0, h / 2 + 0.5, 0.9), gold, false, Material.Metal))
	light(part("ArtLampGlow", V(w * 0.38, 0.12, 0.34), cf * C(0, h / 2 + 0.3, 0.9), "FFE3A3", false, Material.Neon))
end

-- Round gallery ---------------------------------------------------------------------------------------

-- A striped awning over one board. `spot` stands at its foot and faces the middle.
function Decor.awning(spot: CFrame, wide: number, hex: string)
	local roof = spot * C(0, 15.95, 0.75) * CFrame.Angles(rad(22), 0, 0)
	light(part("Awning", V(wide - 1.4, 0.2, 2.7), roof, hex, false, Material.Fabric))
	local stripe = (wide - 1.4) / 5
	for i = 1, 5 do
		local tint = if i % 2 == 1 then hex else cream
		local edge = spot * C((i - 3) * stripe, 15, 2)
		-- The round flap comes out from under its own strip of cloth.
		light(part("AwningCloth", V(stripe, 1, 0.16), edge, tint, false, Material.Fabric))
		local flap = edge * C(0, -0.5, 0) * CFrame.Angles(rad(90), 0, 0)
		light(disc("AwningFlap", flap, stripe, 0.14, tint, false, Material.Fabric))
	end
end

-- Bulbs on a cord that sags between two points.
local function festoon(from: Vector3, to: Vector3, sag: number, count: number, shift: number)
	local last = from
	for i = 1, count + 1 do
		local t = i / (count + 1)
		local point = from:Lerp(to, t) - V(0, 4 * sag * t * (1 - t), 0)
		light(Build.bar("Cord", last, point, 0.12, 0.12, "34304F"))
		if i <= count then
			local hex = ({ "FFE08A", "FF9F86", "8CE6CF", "9BCBFF" })[(i + shift) % 4 + 1]
			light(ball("Bulb", C(point - V(0, 0.4, 0)), 0.75, hex, Material.Neon))
		end
		last = point
	end
end

function Decor.round(base: CFrame, step: number)
	local r = Layout.ring
	-- A painted ring near the boards and a colour wheel around the seat.
	light(disc("RingLine", base * C(0, -0.955, 0), r.wall * 2 - 7, 2, "FFC98F", true))
	light(disc("RingLine", base * C(0, -0.95, 0), r.wall * 2 - 8.4, 2, "FFF0D3", true))
	local wheel = { coral, "FFA64F", gold, "A6D65C", mint, "55C3DD", sky, "8397F5", lilac, "DA8BDD", pink, "FF8480" }
	for i, hex in ipairs(wheel) do
		Build.slice("RingWheel", base * CFrame.Angles(0, rad(i * 30), 0) * C(0, 0.06, 0), 4.6, 8.4, rad(30), 0.1, hex)
	end
	for _, look in ipairs({ { 14.5, 62, sky, 3.2 }, { 14.2, 196, coral, 2.8 }, { 14.8, 292, mint, 3 } }) do
		local spot = base * CFrame.Angles(0, rad(look[2] :: number), 0) * C(0, 0.02, look[1] :: number)
		Props.blot(spot, look[3] :: string, look[4] :: number)
	end
	-- Shrubs and flowers at the feet of the pencils, and lights from tip to tip.
	local tips = {}
	for i = 0, r.panels do
		local post = base * CFrame.Angles(0, rad(r.open + i * step), 0) * C(0, 0, r.wall)
		tips[i] = (post * C(0, 17.6, 0.7)).Position
		if i > 0 and i < r.panels then
			local foot = post * C(0, 0, -1)
			light(ball("RingShrub", foot * C(-0.7, 0.4, 0), 1.9, "58B368"))
			light(ball("RingShrub", foot * C(0.7, 0.3, -0.2), 1.6, "74C96F"))
			light(ball("RingBloom", foot * C(-0.9, 1.2, -0.6), 0.6, ({ pink, gold, cream })[i % 3 + 1]))
			light(ball("RingBloom", foot * C(0.8, 0.9, -0.8), 0.6, ({ gold, cream, pink })[i % 3 + 1]))
		end
	end
	for i = 1, r.panels do
		festoon(tips[i - 1], tips[i], 0.5, 3, i)
	end
	-- Little flags under the beam of the entrance, clear of heads and of the sign.
	local reach = math.sin(rad(r.open)) * (r.wall + 0.7)
	local gate = base * C(0, 16.4, math.cos(rad(r.open)) * (r.wall + 0.7))
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			local x = side * (9.6 + i * 1.9)
			if math.abs(x) < reach - 1 then
				local a, b, c = gate * V(x - 0.8, -0.5, 0), gate * V(x + 0.8, -0.5, 0), gate * V(x, -2.4, 0)
				Build.triangle("GateFlag", a, b, c, rainbow[(i + (if side > 0 then 2 else 0)) % 5 + 1], 0.12)
			end
		end
		local tin = base * CFrame.Angles(0, rad(side * (r.open - 7)), 0) * C(0, 0, r.wall + 1.6)
		plant(tin, if side < 0 then lilac else gold, 2.4)
	end
	Build.pixels(
		"GateHeart",
		gate * C(0, 2.5, 0),
		{ ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." },
		0.55,
		{ ["#"] = coral },
		function()
			return 0.8
		end
	)
end

return Decor
