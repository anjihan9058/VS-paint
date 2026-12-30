--!strict
-- Sketchbook island. The paving is y = 0 and players arrive at the south edge looking north (-Z).
local Build = require(script.Parent.Build)
local Island = require(script.Parent.Island)
local Props = require(script.Parent.PlazaProps)
local Hall = require(script.Parent.PlazaHall)
local Town = require(script.Parent.PlazaTown)
local Art = require(script.Parent.PlazaArt)
local Coast = require(script.Parent.PlazaCoast)
local Showcase = require(script.Parent.PlazaShowcase)
local Plaza = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, blob, at = Build.part, Build.disc, Build.blob, Build.at
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"

-- Twelve hues of the colour wheel around the fountain.
local wheel = {
	"FF7A6B",
	"FF9A5C",
	"FFB84F",
	"FFD95A",
	"C6E26B",
	"86D68A",
	"5FD0B8",
	"5FC3EA",
	"6FA3F5",
	"9C8DF2",
	"CC8CEB",
	"FF8DB8",
}

local cream, edge = "FFF6E3", "E9CFA0"

-- Round floors joined by wide roads, with open lawn in between. Each road to a portal has its colour.
local function floor()
	disc("CourtEdge", C(0, -1.1, 0), 68, 2, edge, true)
	disc("Court", C(0, -1, 0), 65, 2, cream, true)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, (i + 0.5) * math.pi / 6, 0)
		Build.slice("Wheel", C(0, -0.42, 0) * turn, 14.8, 28, math.pi / 6 - 0.03, 1, wheel[i + 1])
	end
	disc("WheelHeart", C(0, -0.4, 0), 30.4, 1.1, "FFF8E8", true)
	disc("FrontEdge", C(0, -1.12, 72), 47, 2, edge, true)
	disc("Front", C(0, -1.02, 72), 44, 2, cream, true)
	disc("CafeEdge", C(-80, -1.12, 48), 33, 2, edge, true)
	disc("Cafe", C(-80, -1.02, 48), 30, 2, cream, true)
	-- The apron in front of the hall.
	part("ApronEdge", V(112, 2, 26), C(0, -1.12, -47), edge, true)
	part("Apron", V(110, 2, 24), C(0, -1.02, -47), cream, true)
	local roads = Island.roads
	for i, name in ipairs({ "centre", "hall", "left", "right", "cafe", "stage", "leftEasel", "rightEasel" }) do
		Art.road(roads[name], cream, edge, -0.004 * i)
	end
	Art.road(roads.two, "FFB49E", coral, 0.02)
	Art.road(roads.four, "A4E8D3", mint, 0.02)
end

-- Two paints, one basin: the left half is orange and the right half is blue.
local function fountain()
	Build.ring("Basin", C(0, 0, 0), 12, 1.9, 2.3, 26, { "FFF8E8", "F3E3C2" }, true, Material.Limestone)
	Build.ring("BasinCap", C(0, 2.2, 0), 11.7, 2.5, 0.4, 26, { "FFFFFF" }, true)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, (i + 0.5) * math.pi / 6, 0)
		Build.slice("Paint", turn, 0, 12.2, math.pi / 6, 1.5 + 0.02 * (i % 2), if i < 6 then sky else coral)
	end
	disc("Stem", C(0, 2.4, 0), 5, 4.8, paper, true, Material.Limestone)
	for i = 0, 1 do
		local y, wide = 4.9 + i * 2.6, 11.4 - i * 5
		disc("Bowl", C(0, y - 0.55, 0), wide * 0.72, 0.6, "F3E3C2", true, Material.Limestone)
		disc("Bowl", C(0, y, 0), wide, 0.7, "FFF8E8", true, Material.Limestone)
		for k = 0, 11 do
			local tint = if k < 6 then sky else coral
			local turn = CFrame.Angles(0, (k + 0.5) * math.pi / 6, 0)
			Build.slice("Paint", C(0, y + 0.4, 0) * turn, 0, wide / 2 - 0.35, math.pi / 6, 0.3, tint)
			-- Thick drips over the lip.
			local drop = (1.3 + (k * 7 % 5) * 0.42) * (1 - i * 0.3)
			local lip = C(0, y + 0.35 - drop / 2, 0) * turn * C(0, 0, wide / 2 + 0.05)
			blob("PaintDrip", lip, V(1.25 - i * 0.4, drop + 0.7, 0.55), tint)
		end
	end
	disc("Stem", C(0, 6.2, 0), 2.4, 2.4, paper, false, Material.Limestone)
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side < 0 then coral else sky
		local jet = Build.hidden("Jet", V(1.4, 0.2, 1.4), C(side * 0.8, 7.9, 0) * CFrame.Angles(0, 0, rad(-side * 16)))
		Build.spray(jet, {
			color = { "FFFFFF", tint, tint },
			rate = 60,
			life = { 0.8, 1.1 },
			speed = { 8, 11 },
			size = { 0.7, 0.35 },
			pull = -34,
			glow = 0.15,
		})
		for i = 0, 2 do
			local turn = CFrame.Angles(0, side * (0.7 + i * 0.85), 0)
			local spout = Build.hidden("Spout", V(0.6, 0.2, 0.6), turn * C(0, 2.3, 11) * CFrame.Angles(rad(-24), 0, 0))
			Build.spray(spout, {
				color = { "FFFFFF", tint },
				rate = 34,
				life = { 0.75, 0.95 },
				speed = { 13, 15 },
				size = { 0.55, 0.3 },
				pull = -34,
				spread = 3,
				glow = 0.15,
			})
		end
	end
end

-- Cat paws lead from the arrival mat to each portal.
local function trails()
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side < 0 then "FFF1EA" else "F0FFFA"
		local road = if side < 0 then Island.roads.two else Island.roads.four
		for i = 0, 8 do
			local t = 0.12 + i * 0.09
			local spot, ahead = Island.along(road, t), Island.along(road, t + 0.02)
			local base = CFrame.lookAt(spot, ahead) * C(if i % 2 == 0 then 1.7 else -1.7, -0.04, 0)
			local steps = { disc("Paw", base, 3.2, 0.1, tint) }
			for k = -1, 1 do
				local toe = base * C(k * 1.45, 0, -2.3 + math.abs(k) * 0.65)
				table.insert(steps, disc("Paw", toe, 1.3, 0.1, tint))
			end
			-- Clients light the paws one after another, towards the portal.
			for _, p in ipairs(steps) do
				p:SetAttribute("Step", i)
				Build.tag(p, "HalfDrawPaw")
			end
		end
	end
	disc("ArrivalInk", C(0, -0.36, 72), 17, 1, ink, true)
	disc("Arrival", C(0, -0.3, 72), 16, 1, gold, true)
	disc("ArrivalPaper", C(0, -0.25, 72), 13.6, 1, paper, true)
	Build.pixels(
		"ArrivalMark",
		C(0, 0.26, 76.6) * CFrame.Angles(rad(-90), 0, 0),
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
		0.86,
		{ ["#"] = ink, a = "FF9A52", b = "76B4FF", w = "FFFFFF", c = "FF7F90" },
		function()
			return 0.04
		end
	)
end

local function garden()
	for _, side in ipairs({ -1, 1 }) do
		Props.lamp(at(side * 30, -34), if side < 0 then gold else mint)
		Props.lamp(at(side * 74, 9), if side < 0 then pink else lilac)
		-- One bed on each lawn beside the middle road.
		Props.bed(at(side * 25, 40), 4.6, if side < 0 then pink else gold, "FFFFFF")
		-- Front seats for the winners' podium.
		Props.bench(at(side * 40, -40, -side * 150), if side < 0 then "F28C6C" else "4FCFAE")
	end
	Props.parasol(at(-86, 44, 20), coral, "FFFFFF")
	Props.parasol(at(-74, 55, 60), sky, "FFFFFF")
	-- Big puddles where the roads start, large enough to read as paint from far away.
	Props.splat(at(-6, 90), coral, 4.6)
	Props.splat(at(2, 41), gold, 5)
	Props.splat(at(-38, -44), mint, 7)
	Props.splat(at(38, -46), pink, 6.4)
end

-- HALF and DRAW stand on two hills. One painted rainbow joins them behind the hall.
local function skyline()
	-- High enough to clear the hilltops and the roof of the hall from the arrival mat.
	local left, right = C(-98, 88, -176) * CFrame.Angles(0, rad(10), 0), C(98, 88, -176) * CFrame.Angles(0, rad(-10), 0)
	Props.letters(left, "HALF", 3.1, { "FF7A59", "FF9152" }, Island.height)
	Props.letters(right, "DRAW", 3.1, { "5AA9F7", "4FBFE8" }, Island.height)
	for i, hex in ipairs({ "FF7A6B", "FFB457", "FFE169", "7FD88F", "6FB6F7", "B493F3" }) do
		local bow = Build.arc("Rainbow", C(0, -88, -206), 206 - i * 3.2, 3.2, 2, -66, 66, 28, { hex })
		for _, p in ipairs(bow) do
			p.Transparency = 0.25
			p.CastShadow = false
			p.CanQuery = false
		end
	end
end

local function spawnPoint()
	local spot = Instance.new("SpawnLocation")
	spot.Name = "Sketchbook"
	spot.Anchored = true
	spot.Transparency = 1
	spot.CanCollide = false
	spot.Size = V(10, 1, 10)
	spot.CFrame = C(0, 0.6, 72)
	spot.Neutral = true
	spot.Duration = 0
	spot.Parent = Build.root
end

Plaza.setCounts = Town.setCounts

function Plaza.build(join: (Player, number) -> (), menu: (Player, string, string?) -> ())
	Props.light()
	Island.build()
	Props.landscape()
	floor()
	fountain()
	trails()
	Hall.build()
	Town.portal(2, at(-50, 4, 32), { hex = coral, dark = "E8503A", light = "FFD0A8" }, join)
	Town.portal(4, at(50, 4, -32), { hex = mint, dark = "1FA98A", light = "C4FFE9" }, join)
	Town.house(
		at(-106, 0, 62),
		{
			wall = "FFE3EA",
			roof = "E9708F",
			roofDark = "C9506F",
			awning = pink,
			caption = "내 작품",
		},
		Town.pictures,
		function(player)
			menu(player, "works")
		end
	)
	Town.house(
		at(106, 0, -62),
		{
			wall = "FFF0CC",
			roof = "F08A4B",
			roofDark = "CC6A30",
			awning = gold,
			caption = "상점",
		},
		Town.paints,
		function(player)
			menu(player, "shop")
		end
	)
	Town.easel(at(-84, -44, 36), coral)
	Town.easel(at(84, -44, -36), sky)
	-- On its own lawn beside the road to the four-player portal.
	Showcase.build(at(82, 46, -62), function(player, id)
		menu(player, "try", id)
	end)
	garden()
	Art.build()
	skyline()
	Coast.build()
	spawnPoint()
	-- Clients keep their loading cover until most of these have arrived.
	Build.root:SetAttribute("Pieces", #Build.root:GetDescendants())
	Build.root.Parent = workspace
end

return Plaza
