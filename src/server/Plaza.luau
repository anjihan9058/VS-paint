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

local function floor()
	disc("Paving", C(0, -1, 0), 128, 2, "FFFAEE", true)
	-- Kerb with openings for the footpaths.
	Build.ring("Kerb", C(0, -0.8, 0), 63.6, 1.8, 1.4, 60, { "FFF4DA", "F0DDB8" }, true, Material.Limestone)
	-- The colour wheel runs on in a painted ring. Three stones share each hue.
	local hues = {}
	for i = 0, 47 do
		hues[i + 1] = wheel[math.floor(((i + 2) % 48) / 4) + 1]
	end
	Build.ring("Band", C(0, -0.1, 0), 52, 2.4, 0.16, 48, hues, false)
	Build.ring("Band", C(0, -0.1, 0), 31.5, 1.6, 0.16, 36, { ink }, false)
	-- The ground is a page of squared paper.
	for i = -9, 9 do
		local across = i * 6.6
		local long = 2 * math.sqrt(62.5 * 62.5 - across * across)
		part("Grid", V(0.28, 0.06, long), C(across, 0, 0), "A6CBE8")
		part("Grid", V(long, 0.06, 0.28), C(0, 0.004, across), "A6CBE8")
	end
	for i = 0, 11 do
		local turn = CFrame.Angles(0, (i + 0.5) * math.pi / 6, 0)
		Build.slice("Wheel", C(0, -0.42, 0) * turn, 14.8, 30, math.pi / 6 - 0.03, 1, wheel[i + 1])
	end
	Build.ring("WheelEdge", C(0, -0.1, 0), 30.2, 0.7, 0.24, 36, { "FFFFFF" }, false)
	disc("WheelHeart", C(0, -0.4, 0), 30.4, 1.1, "FFF8E8", true)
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

-- Cat paws lead from the arrival mat to each portal, and paint footprints to the hall.
local function trails()
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side < 0 then "FFE9DC" else "E6FFF6"
		local a, b, c = V(side * 4, 0, 42), V(side * 27, 0, 38), V(side * 31, 0, 8)
		-- One wide brush stroke lies under the prints, so the way reads from the first look.
		local points = {}
		for i = 0, 22 do
			local t = i / 22
			points[i + 1] = a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
		end
		Art.road(points, if side < 0 then "FF9478" else "6FDDBE", if side < 0 then "F0674A" else "2FB892")
		for i = 0, 11 do
			local t = i / 11
			local spot = a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
			local ahead = a:Lerp(b, t + 0.02):Lerp(b:Lerp(c, t + 0.02), t + 0.02)
			local base = CFrame.lookAt(spot, ahead) * C(if i % 2 == 0 then 0.9 else -0.9, 0.17, 0)
			local steps = { disc("Paw", base, 1.9, 0.1, tint) }
			for k = -1, 1 do
				local toe = base * C(k * 0.85, 0, -1.35 + math.abs(k) * 0.4)
				table.insert(steps, disc("Paw", toe, 0.78, 0.1, tint))
			end
			-- Clients light the paws one after another, towards the portal.
			for _, p in ipairs(steps) do
				p:SetAttribute("Step", i)
				Build.tag(p, "HalfDrawPaw")
			end
		end
	end
	disc("ArrivalInk", C(0, -0.36, 50), 17, 1, ink, true)
	disc("Arrival", C(0, -0.3, 50), 16, 1, gold, true)
	disc("ArrivalPaper", C(0, -0.25, 50), 13.6, 1, paper, true)
	Build.pixels(
		"ArrivalMark",
		C(0, 0.26, 54.6) * CFrame.Angles(rad(-90), 0, 0),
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
	-- Two arcs of lamps. The gaps leave the arrival view and the hall clear.
	for _, side in ipairs({ -1, 1 }) do
		local posts = {}
		for i = 0, 6 do
			local a = side * rad(42 + i * 17.5)
			local hex = ({ coral, gold, mint, sky, lilac, pink })[i % 6 + 1]
			posts[i + 1] = Props.lamp(at(math.sin(a) * 59.5, math.cos(a) * 59.5), hex)
		end
		Props.strings(posts, 2.4)
		Art.gallery(posts, if side < 0 then 0 else 3)
	end
	for i = 0, 35 do
		local degree = i * 10
		-- Openings face the hall, the houses and the three footpaths.
		local open = degree > 140 and degree < 220
			or degree < 11
			or degree > 349
			or math.abs(degree - 60) < 9
			or math.abs(degree - 300) < 9
			or math.abs(degree - 90) < 19
			or math.abs(degree - 270) < 19
			or math.abs(degree - 120) < 9
			or math.abs(degree - 240) < 9
		if not open then
			local a = rad(degree)
			local spot = at(math.sin(a) * 66.6, math.cos(a) * 66.6, degree + 180)
			Props.hedge(spot * C(0, -0.5, 0), 10.4, ({ pink, "FFFFFF", gold })[i % 3 + 1])
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		Props.bed(at(side * 22, 36.5), 3.6, pink, "FFFFFF")
		Props.bed(at(side * 14, -39), 3.2, gold, if side < 0 then coral else sky)
		Props.bed(at(side * 45, -26), 3, lilac, pink)
		Town.smallEasel(at(side * 31, 52, 180 + side * 30))
		-- Front seats for the winners' podium.
		Props.bench(at(side * 28, -34, -side * 140), if side < 0 then "F28C6C" else "4FCFAE")
	end
	Props.bench(at(-50, 14, 104), "8FA8F0")
	Props.bench(at(46, 38, 182), "F2BD4B")
	for _, spot in ipairs({ { -43, 33 }, { -34, 43 }, { -47, 44 } }) do
		local odd = spot[1] == -34
		Props.parasol(at(spot[1], spot[2], spot[1] * 7), if odd then sky else coral, "FFFFFF")
	end
	Props.splat(at(-40, 18), pink, 5)
	Props.splat(at(42, 0), gold, 4.6)
	Props.splat(at(-8, -36), mint, 4.6)
	Props.splat(at(8, -41), pink, 4)
	Props.bucket(at(-44, 20), pink, 3.4, true)
end

-- HALF and DRAW stand on two hills. One painted rainbow joins them behind the hall.
local function skyline()
	-- High enough to clear the hilltops and the roof of the hall from the arrival mat.
	local left, right = C(-98, 71, -176) * CFrame.Angles(0, rad(10), 0), C(98, 71, -176) * CFrame.Angles(0, rad(-10), 0)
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
	spot.CFrame = C(0, 0.6, 50)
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
	Town.portal(2, at(-32, -6, 20), { hex = coral, dark = "E8503A", light = "FFD0A8" }, join)
	Town.portal(4, at(32, -6, -20), { hex = mint, dark = "1FA98A", light = "C4FFE9" }, join)
	Town.house(
		at(-72, -5, 74),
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
		at(72, -5, -74),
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
	Town.easel(at(-62, -38, 44), coral)
	Town.easel(at(62, -38, -44), sky)
	-- Between the four-player portal and the shop, whole in the view of arriving players.
	Showcase.build(at(45.4, 15.8, -64), function(player, id)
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
