--!strict
-- The Hall of Fame: stairs, terrace, a temple on pencil columns and two boards. The winners stand on the lobby floor.
-- What hangs inside, the second floor and its stairs are in PlazaGallery.
local Build = require(script.Parent.Build)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Layout = require(Shared.ExhibitLayout)
local room = Layout.hall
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
	part("Footing", V(105.2, 1.4, 76), C(0, -0.68, -95.5), "D9C6A2", true, Material.Limestone)
	part("Terrace", V(104, 9, 75), C(0, 1.4, -95.5), stone, true, Material.Limestone)
	part("TerraceFloor", V(103, 0.2, 74), C(0, 5.96, -95.5), "E6D6B8", true, Material.CeramicTiles)
	for _, side in ipairs({ -1, 1 }) do
		-- Face of the retaining wall: base, cap, pilasters and painted panels.
		part("WallBase", V(27.4, 1.2, 1), C(side * 38.4, 0.5, -57.7), "D9C6A2", true, Material.Limestone)
		part("WallCap", V(28, 0.9, 1.6), C(side * 38.4, 5.75, -57.8), trim, true)
		part("SideCap", V(1.6, 0.9, 76), C(side * 52, 5.75, -95.5), trim, true)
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
		for i = 0, 13 do
			disc("Baluster", C(side * 51.6, 7.2, -61.5 - i * 5.2), 0.7, 2.2, trim, true)
		end
		part("Rail", V(27, 0.6, 1.2), C(side * 38.6, 8.5, -58.4), trim, true)
		part("Rail", V(1.2, 0.6, 73), C(side * 51.6, 8.5, -94.5), trim, true)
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
	part("Runner", V(13, 0.1, 12.6), C(0, 8.1, -75.5), carpet, false, Material.Fabric)
	for _, side in ipairs({ -1, 1 }) do
		part("RunnerEdge", V(0.5, 0.14, 10), C(side * 7, 6.12, -63), gold)
		part("RunnerEdge", V(0.5, 0.14, 12.6), C(side * 6, 8.12, -75.5), gold)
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
	part("TempleStep", V(100, 1, 64), C(0, 6.5, -99.4), stone, true, Material.Limestone)
	part("TempleFloor", V(96, 1, 61), C(0, 7.5, -99.9), "E6D6B8", true, Material.CeramicTiles)
	local tints = {
		{ coral, "DE5C3E" },
		{ gold, "DFA52A" },
		{ mint, "34AE8F" },
		{ sky, "3E8BDB" },
		{ lilac, "9468DA" },
		{ pink, "E56C9B" },
	}
	-- The middle bay is twice as wide as the others, so the winners show from the lobby.
	for i, tint in ipairs(tints) do
		column(C(({ -38.5, -26, -13.5, 13.5, 26, 38.5 })[i], 8, -73.4), tint[1], tint[2])
	end
	-- Hall behind the columns.
	part("BackWall", V(90, 21 + lift, 1.4), C(0, 18.5 + lift / 2, room.back - 0.7), navy, true)
	for _, side in ipairs({ -1, 1 }) do
		part(
			"SideWall",
			V(1.4, 21 + lift, 51),
			C(side * (room.wall + 0.7), 18.5 + lift / 2, -103.8),
			stone,
			true,
			Material.Limestone
		)
		for i = 0, 4 do
			local spot = C(side * (room.wall + 1.5), 19 + lift / 2, -84.6 - i * 9.6)
				* CFrame.Angles(0, side * math.pi / 2, 0)
			part("WindowEdge", V(5.2, 12, 0.4), spot, gold)
			local glass = part("Window", V(4.2, 11, 0.5), spot, ({ sky, lilac, pink, gold, mint })[i + 1])
			glass.Material = Material.Neon
			glass.Transparency = 0.25
		end
	end
	-- Entablature.
	part("Architrave", V(94, 1.6, 63), C(0, 29.8 + lift, -99.9), trim, true)
	part("Frieze", V(91, 7, 60.4), C(0, 34.1 + lift, -99.9), navy, true)
	part("FriezeLine", V(91.6, 0.5, 61), C(0, 31 + lift, -99.9), gold, false, Material.Metal)
	part("Cornice", V(96, 1.2, 64.6), C(0, 38.2 + lift, -99.9), trim, true)
	part("CorniceLine", V(94.4, 0.5, 63), C(0, 37.4 + lift, -99.9), gold, false, Material.Metal)
	local face = part("HallSign", V(56, 6.2, 0.4), C(0, 34.2 + lift, -69.6), navy)
	Build.label(face, Back, "명예의 전당", "FFD75E", 0.02)
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 1 do
			local star = part(
				"Star",
				V(2.4, 2.4, 0.5),
				C(side * (33 + i * 5.4), 34.2 + lift, -69.5) * CFrame.Angles(0, 0, rad(45)),
				gold,
				false,
				Material.Metal
			)
			star.CastShadow = false
		end
	end
	-- Pediment and roof.
	local eave = C(0, 38.8 + lift, -99.9)
	Build.gable("Pediment", eave, 94, 15, 61, "FBEFD4")
	Build.roof(eave, 98, 15.6, 64, 1.3, coral, sky, trim)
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
		ball("RoofBall", C(side * 48, 40.6 + lift, -68.6), 2.6, gold, Material.Metal)
	end
	-- Falling stars fill the corners of the pediment.
	for _, side in ipairs({ -1, 1 }) do
		for i, spot in ipairs({ { 15, 44, 3.6 }, { 22, 42.6, 2.8 }, { 28.4, 41.4, 2.1 } }) do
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
		local cloth = C(side * 32.25, 21.4 + lift, -72.6)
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
	disc("CatFoot", C(0, 56.1 + lift, -76), 7.4, 1.4, trim, true)
	Build.pixels("Mascot", C(0, 56.7 + lift, -76), cat, 0.56, fur, function(row)
		return if row >= 5 and row <= 11 then 3.6 else 2.7
	end)
end

-- The golden brush turns over the round stage in the middle of the hall, and shows from the lobby.
local function relic()
	local base = C(0, room.stage.y, room.stage.z)
	disc("RelicStep", base * C(0, 0.5, 0), 9.4, 1, trim, true)
	disc("RelicStep", base * C(0, 1.1, 0), 8.2, 0.4, gold, true, Material.Metal)
	disc("RelicBase", base * C(0, 2.6, 0), 6, 2.8, navy, true)
	disc("RelicBase", base * C(0, 4.1, 0), 7, 0.4, gold, false, Material.Metal)
	local pivot = base * C(0, 13, 0)
	local lean = pivot * CFrame.Angles(0, 0, rad(24))
	local brush = {
		disc("Relic", lean * C(0, -3.9, 0), 1.2, 9.6, "FFC83D", false, Material.Metal),
		disc("Relic", lean * C(0, 1.8, 0), 2, 2.4, "FFF1B8", false, Material.Metal),
		blob("RelicTip", lean * C(0, 4.7, 0), V(2.8, 5, 2.8), "FFE27A"),
	}
	brush[3].Material = Material.Neon
	for _, p in ipairs(brush) do
		animate(p, "turn", 0, pivot)
	end
	for _, p in ipairs(Build.arc("RelicHalo", pivot, 7.6, 0.6, 0.6, 0, 360, 24, { "FFE9A6" }, Material.Neon)) do
		p.CastShadow = false
		animate(p, "turn", 0, pivot)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFD98A")
	glow.Range = 30
	glow.Brightness = 1
	glow.Parent = brush[3]
	Build.spray(brush[2], {
		color = { "FFF6D0", "FFC845" },
		rate = 16,
		life = { 1.6, 2.6 },
		speed = { 1, 3 },
		size = { 0.7, 0 },
		spread = 180,
		glow = 0.9,
	})
end

-- Places and tints for first, second and third.
Hall.podium = {
	{ x = 0, height = 3.8, hex = "FFC83D", dark = "D99A2B", name = "1", scale = 2, width = 8.6 },
	{ x = -8.3, height = 2.9, hex = "D5DCEA", dark = "9BA6BC", name = "2", scale = 1.7, width = 7.8 },
	{ x = 8.3, height = 2.3, hex = "E3A06B", dark = "B56F3D", name = "3", scale = 1.7, width = 7.8 },
}

-- The middle of the lobby floor. First place stands a step in front of the other two.
local function spot(place: any): CFrame
	return C(place.x, Layout.podium.y, Layout.podium.z + (if place.x == 0 then 1.4 else 0))
end

-- Names are on both sides, for people who come out of the hall.
local plates: { { TextLabel } } = {}
local tallies: { { TextLabel } } = {}

local function podium()
	for i, place in ipairs(Hall.podium) do
		local base = spot(place)
		local h = place.height
		part("Podium", V(place.width, h, 8), base * C(0, h / 2, 0), trim, true)
		part("PodiumCap", V(place.width + 0.5, 0.5, 8.5), base * C(0, h, 0), place.hex, true, Material.Metal)
		part("PodiumFoot", V(place.width + 0.3, 0.5, 8.3), base * C(0, 0.25, 0), place.hex, false, Material.Metal)
		disc("Medal", base * C(0, h + 0.4, 0), 7, 0.5, place.dark, true, Material.Metal)
		disc("Medal", base * C(0, h + 0.6, 0), 6.2, 0.5, place.hex, true, Material.Metal)
		plates[i], tallies[i] = {}, {}
		for _, turn in ipairs({ 0, math.pi }) do
			local side = base * CFrame.Angles(0, turn, 0) * C(0, h / 2 + 0.05, 4.1)
			local plate = part("NamePlate", V(place.width - 0.8, h - 0.7, 0.2), side, navy)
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
			table.insert(plates[i], line(0.04, 0.54, "FFFFFF"))
			local tally = line(0.6, 0.36, place.hex)
			tally:AddTag("HalfDrawLocalized")
			table.insert(tallies[i], tally)
		end
		local light = Instance.new("SpotLight")
		light.Color = Color3.fromHex("FFF1D0")
		light.Face = Enum.NormalId.Top
		light.Angle = 70
		light.Range = 26
		light.Brightness = 1.6
		light.Parent = part("PodiumLamp", V(1, 0.2, 0.5), base * C(0, h + 0.35, 3.85), place.hex)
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
	local base = spot(place) * C(0, place.height + 0.85, 0)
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
	return spot(place) * C(0, place.height + 0.85, 0) * CFrame.Angles(0, math.pi, 0)
end

function Hall.setPodium(rank: number, name: string?, count: number, statue: Model?)
	for side, plate in ipairs(plates[rank]) do
		plate.Text = name or "이 자리의 주인공은?"
		tallies[rank][side].Text = if name then "추천 " .. count .. "개" else rank .. "등"
	end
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
