--!strict
-- The Hall of Fame: stairs, terrace, a temple on pencil columns, the winners' podium and two boards.
-- What hangs inside, the second floor and its stairs are in PlazaGallery.
local Build = require(script.Parent.Build)
local Hall = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local Back = Build.back
local part, disc, ball, blob, animate = Build.part, Build.disc, Build.ball, Build.blob, Build.animate
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"
local stone, trim, navy = "EFE3CB", "FFF8E8", "2E2B52"
local carpet, velvet = "D23F5B", "A92F49"
-- Everything above the ground floor stands this much higher than on a hall of one floor.
local lift = 8

-- The cat statue is pixel art given depth.
local cat = {
	".........#........",
	".......#####......",
	"...##.##rrr##.##..",
	"...#a##rrrrr##b#..",
	"...#aa#######bb#..",
	"...#aaaaabbbbbb#..",
	"..#aaaaaabbbbbbb#.",
	"..#aa##aabbb##bb#.",
	"..#aa##aabbb##bb#.",
	"..#ccaa#ww#bbbcc#.",
	"...#aaww##wwbbb#..",
	"....##wwwwwww##...",
	"....#aa#####bb#...",
	"....#####yy####...",
	"......#bb#bb#.....",
	".....##bb#bb##....",
	".....#www#www#....",
	".....#########....",
}
local fur: { [string]: string } = {
	["#"] = ink,
	a = "FF9A52",
	b = "76B4FF",
	r = "F0564E",
	w = paper,
	c = "FF7F90",
	y = gold,
}

local function terrace()
	-- Reaches down to the lawn, which lies a little lower than the floor.
	part("Footing", V(105.2, 1.4, 51), C(0, -0.68, -83), "D9C6A2", true, Material.Limestone)
	part("Terrace", V(104, 9, 50), C(0, 1.4, -83), stone, true, Material.Limestone)
	part("TerraceFloor", V(103, 0.2, 49), C(0, 5.96, -83), "F6EDD9", true, Material.CeramicTiles)
	for _, side in ipairs({ -1, 1 }) do
		-- Face of the retaining wall: base, cap, pilasters and painted panels.
		part("WallBase", V(27.4, 1.2, 1), C(side * 38.4, 0.5, -57.7), "D9C6A2", true, Material.Limestone)
		part("WallCap", V(28, 0.9, 1.6), C(side * 38.4, 5.75, -57.8), trim, true)
		part("SideCap", V(1.6, 0.9, 51), C(side * 52, 5.75, -83), trim, true)
		for i = 0, 4 do
			local x = side * (26.4 + i * 6.3)
			part("Pilaster", V(1.3, 5.4, 0.9), C(x, 2.7, -57.6), trim)
			if i < 4 then
				local tint = ({ coral, gold, mint, sky, lilac, pink, coral, gold })[i + (if side < 0 then 1 else 5)]
				part("Panel", V(4, 3.2, 0.3), C(x + side * 3.15, 3.1, -57.9), tint)
				part("PanelStripe", V(4, 0.4, 0.34), C(x + side * 3.15, 2.5, -57.88), paper)
			end
		end
		-- Balustrade.
		for i = 0, 7 do
			disc("Baluster", C(side * (26.4 + i * 3.6), 7.2, -58.4), 0.7, 2.2, trim, true)
		end
		for i = 0, 12 do
			disc("Baluster", C(side * 51.6, 7.2, -61.5 - i * 3.6), 0.7, 2.2, trim, true)
		end
		part("Rail", V(27, 0.6, 1.2), C(side * 38.6, 8.5, -58.4), trim, true)
		part("Rail", V(1.2, 0.6, 48), C(side * 51.6, 8.5, -82), trim, true)
		ball("RailBall", C(side * 51.6, 9.5, -58.4), 1.9, gold, Material.Metal)
	end
end

local function stairs()
	for i = 1, 12 do
		local depth = 13 - i
		local z = -58 + depth / 2
		part("Stair", V(44, 0.5, depth), C(0, i * 0.5 - 0.25, z), if i % 2 == 0 then trim else stone)
		local lip = -46 - (i - 1)
		part("Carpet", V(15, 0.08, 1.02), C(0, i * 0.5 + 0.03, lip - 0.5), carpet, false, Material.Fabric)
		part("Carpet", V(15, 0.52, 0.08), C(0, i * 0.5 - 0.23, lip + 0.03), velvet, false, Material.Fabric)
	end
	-- Walkers use a smooth ramp instead of the real steps.
	local ramp = Build.wedge("Ramp", V(44, 6, 12), C(0, 3, -52) * CFrame.Angles(0, math.pi, 0), stone, true)
	ramp.Transparency = 1
	ramp.CastShadow = false
	part("Runner", V(15, 0.1, 10), C(0, 6.1, -63), carpet, false, Material.Fabric)
	part("Runner", V(13, 0.1, 30), C(0, 8.1, -84), carpet, false, Material.Fabric)
	for _, side in ipairs({ -1, 1 }) do
		part("RunnerEdge", V(0.5, 0.14, 10), C(side * 7, 6.12, -63), gold)
		part("RunnerEdge", V(0.5, 0.14, 30), C(side * 6, 8.12, -84), gold)
		part("Cheek", V(3, 9, 14), C(side * 23.5, 2.7, -52), stone, true, Material.Limestone)
		part("CheekCap", V(3.8, 0.8, 14.8), C(side * 23.5, 7.5, -52), trim, true)
		-- Paint braziers.
		local hex = if side < 0 then coral else sky
		local base = C(side * 23.5, 7.9, -47)
		disc("BrazierStem", base * C(0, 0.8, 0), 1.2, 1.6, gold, true, Material.Metal)
		disc("BrazierBowl", base * C(0, 2, 0), 4, 1.2, ink, true)
		disc("BrazierRim", base * C(0, 2.6, 0), 4.4, 0.3, gold, false, Material.Metal)
		local flame = blob("BrazierPaint", base * C(0, 2.9, 0), V(3.4, 1.8, 3.4), hex)
		flame.Material = Material.Neon
		flame.CastShadow = false
		Build.spray(flame, {
			color = { "FFFFFF", hex, hex },
			rate = 26,
			life = { 0.7, 1.3 },
			speed = { 5, 9 },
			size = { 1.5, 0 },
			glow = 0.6,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(hex)
		light.Range = 26
		light.Brightness = 1
		light.Parent = flame
	end
end

-- Pencil columns. The eraser end stands on the plinth.
local function column(base: CFrame, hex: string, dark: string)
	part("Plinth", V(6.8, 1.2, 6.8), base * C(0, 0.6, 0), trim, true)
	disc("Eraser", base * C(0, 1.8, 0), 5.3, 1.3, "FF9FB2", true)
	disc("Ferrule", base * C(0, 2.9, 0), 5.5, 1.1, "FFD36B", false, Material.Metal)
	disc("FerruleBand", base * C(0, 2.9, 0), 5.7, 0.3, "D99A2B", false, Material.Metal)
	disc("Column", base * C(0, 10.4 + lift / 2, 0), 4.9, 14 + lift, hex, true)
	-- Six dark ridges read as the edges of a pencil.
	for i = 0, 5 do
		local turn = CFrame.Angles(0, i * math.pi / 3 + 0.3, 0)
		part("Ridge", V(0.45, 14 + lift, 0.3), base * turn * C(0, 10.4 + lift / 2, 2.4), dark)
	end
	local top = base * C(0, lift, 0)
	Build.cone("PencilWood", top * C(0, 17.4, 0), 4.9, 1.9, 3, "F0CC98", 3.5)
	disc("PencilLead", top * C(0, 19.5, 0), 3.5, 0.6, hex)
	part("Capital", V(6.6, 1.2, 6.6), top * C(0, 20.4, 0), trim, true)
	part("CapitalGold", V(7, 0.35, 7), top * C(0, 19.7, 0), gold, false, Material.Metal)
end

local function temple()
	part("TempleStep", V(86, 1, 42), C(0, 6.5, -88.4), stone, true, Material.Limestone)
	part("TempleFloor", V(82, 1, 38), C(0, 7.5, -88.4), "F6EDD9", true, Material.CeramicTiles)
	local tints = {
		{ coral, "DE5C3E" },
		{ gold, "DFA52A" },
		{ mint, "34AE8F" },
		{ sky, "3E8BDB" },
		{ lilac, "9468DA" },
		{ pink, "E56C9B" },
	}
	for i, tint in ipairs(tints) do
		local x = (i - 3.5) * 13.2
		column(C(x, 8, -73.4), tint[1], tint[2])
	end
	-- Hall behind the columns.
	part("BackWall", V(76, 21 + lift, 1.4), C(0, 18.5 + lift / 2, -106), navy, true)
	for _, side in ipairs({ -1, 1 }) do
		part("SideWall", V(1.4, 21 + lift, 28), C(side * 37.4, 18.5 + lift / 2, -92), stone, true, Material.Limestone)
		for i = 0, 2 do
			local spot = C(side * 38.2, 19 + lift / 2, -83 - i * 9) * CFrame.Angles(0, side * math.pi / 2, 0)
			part("WindowEdge", V(5.2, 12, 0.4), spot, gold)
			local glass = part("Window", V(4.2, 11, 0.5), spot, ({ sky, lilac, pink })[i + 1])
			glass.Material = Material.Neon
			glass.Transparency = 0.25
		end
	end
	-- Entablature.
	part("Architrave", V(80, 1.6, 40), C(0, 29.8 + lift, -88.4), trim, true)
	part("Frieze", V(77, 7, 37.4), C(0, 34.1 + lift, -88.4), navy, true)
	part("FriezeLine", V(77.6, 0.5, 38), C(0, 31 + lift, -88.4), gold, false, Material.Metal)
	part("Cornice", V(82, 1.2, 41.6), C(0, 38.2 + lift, -88.4), trim, true)
	part("CorniceLine", V(80.4, 0.5, 40), C(0, 37.4 + lift, -88.4), gold, false, Material.Metal)
	local face = part("HallSign", V(56, 6.2, 0.4), C(0, 34.2 + lift, -69.6), navy)
	Build.label(face, Back, "명예의 전당", "FFD75E", 0.02)
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 1 do
			local star = part(
				"Star",
				V(2.4, 2.4, 0.5),
				C(side * (31.5 + i * 4.2), 34.2 + lift, -69.5) * CFrame.Angles(0, 0, rad(45)),
				gold,
				false,
				Material.Metal
			)
			star.CastShadow = false
		end
	end
	-- Pediment and roof.
	local eave = C(0, 38.8 + lift, -88.4)
	Build.gable("Pediment", eave, 80, 14, 38, "FBEFD4")
	Build.roof(eave, 84, 14.7, 41, 1.3, coral, sky, trim)
	Build.pixels(
		"Crest",
		C(0, 39.8 + lift, -69.2),
		{
			".##......##.",
			".#a#....#b#.",
			".#aa####bb#.",
			"#aaaaabbbbb#",
			"#a#aaabbb#b#",
			"#a#aaabbb#b#",
			"#caaawwbbbc#",
			".#aaw##wbb#.",
			"..########..",
		},
		0.92,
		fur,
		function()
			return 1
		end
	)
	for _, side in ipairs({ -1, 1 }) do
		-- Laurel leaves on both sides of the crest.
		for i = 0, 6 do
			local a = rad(18 + i * 21)
			local spot = C(side * math.sin(a) * 8.6, 45 + lift - math.cos(a) * 6, -69.2)
			local leaf = blob("Laurel", spot * CFrame.Angles(0, 0, side * (a + 0.5)), V(1, 2.6, 0.6), gold)
			leaf.Material = Material.Metal
		end
		ball("RoofBall", C(side * 41, 40.6 + lift, -68.6), 2.6, gold, Material.Metal)
	end
	-- Falling stars fill the corners of the pediment.
	for _, side in ipairs({ -1, 1 }) do
		for i, spot in ipairs({ { 14, 43.4, 3.2 }, { 20, 42, 2.4 }, { 25.6, 41, 1.8 } }) do
			Build.pixels(
				"GableStar",
				C(side * spot[1], spot[2] + lift - spot[3] / 2, -69.2),
				{ "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#." },
				spot[3] / 6,
				{ ["#"] = if side < 0 then "FF9A52" else "76B4FF" },
				function()
					return 0.5 + i * 0.05
				end
			)
		end
		-- Long banners hang between the outer columns.
		local cloth = C(side * 26.4, 21.4 + lift, -72.6)
		local hex = if side < 0 then coral else sky
		part("Banner", V(6.2, 13, 0.2), cloth, hex, false, Material.Fabric)
		part("BannerTrim", V(6.2, 0.9, 0.26), cloth * C(0, -6, 0), gold)
		part("BannerRod", V(7.4, 0.4, 0.4), cloth * C(0, 6.6, 0), gold, false, Material.Metal)
		for _, s in ipairs({ -1, 1 }) do
			local tail = cloth * C(s * 1.55, -7.6, 0) * CFrame.Angles(0, s * math.pi / 2, math.pi)
			Build.wedge("Banner", V(0.2, 2.2, 3.1), tail, hex, false, Material.Fabric)
		end
		Build.pixels(
			"BannerMark",
			cloth * C(0, -2.4, 0.14),
			{
				".#.#.",
				"#####",
				"#####",
				".###.",
				"..#..",
			},
			0.86,
			{ ["#"] = paper },
			function()
				return 0.16
			end
		)
	end
	-- The mascot watches from the ridge.
	disc("CatFoot", C(0, 55.2 + lift, -76), 7.4, 1.4, trim, true)
	Build.pixels("Mascot", C(0, 55.8 + lift, -76), cat, 0.56, fur, function(row)
		return if row >= 5 and row <= 11 then 3.6 else 2.7
	end)
end

-- The golden brush floats inside the hall under its own lights.
local function relic()
	local base = C(0, 8, -96)
	disc("RelicStep", base * C(0, 0.4, 0), 13, 0.8, trim, true)
	disc("RelicStep", base * C(0, 1.1, 0), 10, 0.8, gold, true, Material.Metal)
	disc("RelicBase", base * C(0, 2.7, 0), 6, 2.6, navy, true)
	disc("RelicBase", base * C(0, 4.1, 0), 6.8, 0.4, gold, false, Material.Metal)
	local pivot = base * C(0, 12, 0)
	local lean = pivot * CFrame.Angles(0, 0, rad(24))
	local brush = {
		disc("Relic", lean * C(0, -3, 0), 0.9, 7.4, "FFC83D", false, Material.Metal),
		disc("Relic", lean * C(0, 1.4, 0), 1.5, 1.8, "FFF1B8", false, Material.Metal),
		blob("RelicTip", lean * C(0, 3.6, 0), V(2.1, 3.8, 2.1), "FFE27A"),
	}
	brush[3].Material = Material.Neon
	for _, p in ipairs(brush) do
		animate(p, "turn", 0, pivot)
	end
	local halo = Build.arc("RelicHalo", pivot, 6, 0.5, 0.5, 0, 360, 24, { "FFE9A6" }, Material.Neon)
	for _, p in ipairs(halo) do
		p.CastShadow = false
		animate(p, "turn", 0, pivot)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFD98A")
	glow.Range = 44
	glow.Brightness = 2.2
	glow.Parent = brush[3]
	Build.spray(brush[2], {
		color = { "FFF6D0", "FFC845" },
		rate = 18,
		life = { 1.6, 2.6 },
		speed = { 1, 3 },
		size = { 0.7, 0 },
		spread = 180,
		glow = 0.9,
	})
	-- Four emblems on the back wall, one over each picture of the week: heart, star, brush and crown.
	local emblems = {
		{ hex = coral, rows = { ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." } },
		{ hex = gold, rows = { "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#." } },
		{ hex = sky, rows = { ".....##", "....###", "...###.", ".#.##..", "###....", "##....." } },
		{ hex = lilac, rows = { "#..#..#", "##.#.##", "#######", "#######", "#######", "#######" } },
	}
	for i, emblem in ipairs(emblems) do
		local spot = C(({ -23.2, -13, 13, 23.2 })[i], 18.5, -105.2)
		local strips = Build.pixels(
			"Emblem",
			spot * C(0, -0.9, 0.2),
			emblem.rows,
			0.31,
			{ ["#"] = emblem.hex },
			function()
				return 0.4
			end
		)
		for _, p in ipairs(strips) do
			p.Material = Material.Neon
			p.CastShadow = false
		end
	end
	for x = -4, 4 do
		for z = 0, 2 do
			local spot = C(x * 7.6 + z * 2, 28.9 + lift, -80 - z * 9) * CFrame.Angles(0, rad(45), 0)
			part("CeilingStar", V(0.9, 0.2, 0.9), spot, "FFE7A8", false, Material.Neon)
		end
	end
end

-- Places and tints for first, second and third.
Hall.podium = {
	{ x = 0, height = 6.4, hex = "FFC83D", dark = "D99A2B", name = "1", scale = 2.2 },
	{ x = -11.5, height = 5, hex = "D5DCEA", dark = "9BA6BC", name = "2", scale = 1.9 },
	{ x = 11.5, height = 4, hex = "E3A06B", dark = "B56F3D", name = "3", scale = 1.9 },
}

local plates: { TextLabel } = {}
local tallies: { TextLabel } = {}

local function podium()
	for i, place in ipairs(Hall.podium) do
		local base = C(place.x, 6, -63.6)
		local h = place.height
		part("Podium", V(11, h, 8), base * C(0, h / 2, 0), trim, true)
		part("PodiumCap", V(11.6, 0.5, 8.6), base * C(0, h, 0), place.hex, true, Material.Metal)
		part("PodiumFoot", V(11.4, 0.5, 8.4), base * C(0, 0.25, 0), place.hex, false, Material.Metal)
		disc("Medal", base * C(0, h + 0.4, 0), 7.6, 0.5, place.dark, true, Material.Metal)
		disc("Medal", base * C(0, h + 0.6, 0), 6.8, 0.5, place.hex, true, Material.Metal)
		local plate = part("NamePlate", V(9.6, h - 1.2, 0.2), base * C(0, h / 2 + 0.05, 4.1), navy)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 40
		surface.LightInfluence = 0
		surface.Parent = plate
		local function line(y: number, height: number, hex: string): TextLabel
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Position = UDim2.fromScale(0.03, y)
			text.Size = UDim2.fromScale(0.94, height)
			text.FontFace = Build.font
			text.TextScaled = true
			text.TextColor3 = Color3.fromHex(hex)
			text.Parent = surface
			return text
		end
		plates[i] = line(0.06, 0.5, "FFFFFF")
		tallies[i] = line(0.58, 0.36, place.hex)
		local light = Instance.new("SpotLight")
		light.Color = Color3.fromHex("FFF1D0")
		light.Face = Enum.NormalId.Top
		light.Angle = 70
		light.Range = 26
		light.Brightness = 1.6
		light.Parent = part("PodiumLamp", V(1, 0.2, 1), base * C(0, h + 0.3, 5), place.hex)
	end
end

-- Notice boards on both wings. Rows are filled by the ranking service.
Hall.boards = {} :: { [string]: Part }

local function board(id: string, title: string, side: number, hex: string)
	local base = C(side * 38, 6, -66) * CFrame.Angles(0, rad(-side * 14), 0)
	for _, x in ipairs({ -1, 1 }) do
		Build.pencil(base * C(x * 10.4, 0, -0.4), hex, 1.8, 20)
	end
	part("BoardEdge", V(20.6, 19, 1), base * C(0, 10.6, 0), ink, true)
	part("BoardPaper", V(19.6, 18, 0.3), base * C(0, 10.6, 0.5), paper)
	local head = part("BoardHead", V(22, 4, 1.8), base * C(0, 20.6, 0.1), hex, true)
	Build.label(head, Back, title, "FFFFFF", 0.12)
	part("BoardHeadTrim", V(22.8, 0.6, 2.2), base * C(0, 22.8, 0.1), gold, false, Material.Metal)
	local sheet = part("BoardSheet", V(18.4, 15.6, 0.1), base * C(0, 10, 0.72), paper)
	sheet:SetAttribute("Board", id)
	Build.tag(sheet, "HalfDrawBoard")
	Hall.boards[id] = sheet
end

-- A plain bust stands in until a player earns the spot.
local function placeholder(place: any): Model
	local model = Instance.new("Model")
	model.Name = "Placeholder"
	local s = place.scale
	local base = C(place.x, 6 + place.height + 0.85, -63.6)
	local pieces = {
		part("Leg", V(0.95, 2, 1) * s, base * C(-0.5 * s, s, 0), place.hex, false, Material.Metal),
		part("Leg", V(0.95, 2, 1) * s, base * C(0.5 * s, s, 0), place.hex, false, Material.Metal),
		part("Torso", V(2, 2, 1) * s, base * C(0, 3 * s, 0), place.hex, false, Material.Metal),
		part("Arm", V(0.95, 2, 1) * s, base * C(-1.5 * s, 3 * s, 0), place.hex, false, Material.Metal),
		part("Arm", V(0.95, 2, 1) * s, base * C(1.5 * s, 3 * s, 0), place.hex, false, Material.Metal),
		part("Head", V(1.2, 1.2, 1.2) * s, base * C(0, 4.65 * s, 0), place.hex, false, Material.Metal),
	}
	Build.label(pieces[6], Back, "?", ink, 0.05)
	for _, p in ipairs(pieces) do
		p.Parent = model
	end
	model.Parent = Build.root
	return model
end

local statues: { [number]: Model } = {}

-- Where the soles of a statue rest. It faces the plaza.
function Hall.stand(rank: number): CFrame
	local place = Hall.podium[rank]
	return C(place.x, 6 + place.height + 0.85, -63.6) * CFrame.Angles(0, math.pi, 0)
end

function Hall.setPodium(rank: number, name: string?, count: number, statue: Model?)
	plates[rank].Text = name or "이 자리의 주인공은?"
	tallies[rank].Text = if name then "추천 " .. count .. "개" else rank .. "등"
	if statues[rank] then
		statues[rank]:Destroy()
	end
	local model = statue or placeholder(Hall.podium[rank])
	model.Parent = Build.root
	statues[rank] = model
end

function Hall.build()
	terrace()
	stairs()
	temple()
	relic()
	podium()
	board("week", "이번 주 추천 TOP 10", -1, coral)
	board("all", "명예의 전당 TOP 10", 1, sky)
	for rank = 1, 3 do
		Hall.setPodium(rank, nil, 0)
	end
end

return Hall
