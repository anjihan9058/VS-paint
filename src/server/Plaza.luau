--!strict
-- Sketchbook island. The paving is y = 0 and players arrive at the south edge looking north (-Z).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Layout = require(Shared.ExhibitLayout)
local Build = require(script.Parent.Build)
local Island = require(script.Parent.Island)
local Props = require(script.Parent.PlazaProps)
local Hall = require(script.Parent.PlazaHall)
local Decor = require(script.Parent.GalleryDecor)
local Town = require(script.Parent.PlazaTown)
local Art = require(script.Parent.PlazaArt)
local Coast = require(script.Parent.PlazaCoast)
local Showcase = require(script.Parent.PlazaShowcase)
local QuizCorner = require(script.Parent.PlazaQuiz)
local Gallery = require(script.Parent.PlazaGallery)
local Plaza = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local disc, blob, at = Build.disc, Build.blob, Build.at
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"

-- One big floor in two colours, with nothing in the middle but paint: paw prints and three big puddles.
local function floor()
	local base = C(Island.floor.x, 0, Island.floor.z)
	local radius = Island.floor.radius
	disc("Floor", base * C(0, -1, 0), radius * 2, 2, "86CAF8", true)
	-- Joins the floor to the foot of the hall, so no lawn shows in between.
	Build.part("Floor", V(106, 2, 22), C(0, -1.06, -49), "86CAF8", true)
	-- The lighter middle has a wavy outline, like paint poured from a tin.
	local pools = { { 0, -14, 116 }, { -20, -20, 100 }, { 21, -7, 98 }, { 16, -30, 88 } }
	for i, spot in ipairs(pools) do
		disc("FloorMiddle", base * C(spot[1], -0.95 + i * 0.001, spot[2]), spot[3], 2, "FFE7BE", true)
	end
	-- Big cylinders are drawn with straight sides, so smaller ones along the outline round it off.
	local waves = 34
	for i = 1, waves do
		local a = i * 2 * math.pi / waves
		local dx, dz = math.sin(a), math.cos(a)
		local far = 0
		for _, spot in ipairs(pools) do
			-- Where a line from the middle of the floor leaves this circle.
			local x, z = -spot[1], -14 - spot[2]
			local b = x * dx + z * dz
			far = math.max(far, -b + math.sqrt(b * b - (x * x + z * z) + (spot[3] / 2) ^ 2))
		end
		local wide = 14 + (i * 5 % 4) * 2.4
		local reach = far - wide * 0.34
		local spot = base * C(dx * reach, 0.0005 + i * 0.0001, -14 + dz * reach)
		disc("FloorMiddle", spot, wide, 0.1, "FFE7BE")
	end
	-- Faint dabs, so the floor does not read as one flat sheet.
	for i = 1, 40 do
		local a = i * 2.4
		local far = radius - 15 + (i * 7 % 5) * 2.2
		local spot = base * C(math.sin(a) * far, 0, math.cos(a) * far)
		disc("FloorDab", spot * C(0, -0.035 + i * 0.001, 0), 3.5 + (i * 5 % 4) * 1.7, 0.1, "A3D8FB")
	end
	-- The same around the arrival mat, where the camera looks down on the most floor.
	for i, spot in ipairs({
		{ -13, 80, 5 },
		{ 12, 82, 7 },
		{ -4, 90, 8 },
		{ 20, 95, 5 },
		{ -20, 97, 7 },
		{ 42, 74, 6 },
		{ -44, 82, 5 },
		{ 6, 104, 6 },
	}) do
		disc("FloorDab", C(spot[1], 0.01 + i * 0.001, spot[2]), spot[3], 0.1, "A3D8FB")
	end
	for i = 1, 16 do
		local a = i * 2.4
		local far = 10.5 * math.sqrt(i)
		local spot = base * C(math.sin(a) * far, 0, math.cos(a) * far - 14)
		disc("FloorDab", spot * C(0, 0.01 + i * 0.001, 0), 5 + (i * 5 % 4) * 1.8, 0.1, "FFF0D3")
	end
	-- Rounded steps around the floor, orange on the left and blue on the right like the halves of a drawing. Low
	-- enough to walk over from either side. They leave room for the hall, the fountain and the stage.
	local steps, round = 80, 0.85
	local function open(degree: number): boolean
		return degree > 140 and degree < 220 or math.abs(degree - 53) < 8 or math.abs(degree - 307) < 9.5
	end
	for _, tier in ipairs({
		{ reach = radius - 2.6, width = 3.6, top = 0.75, left = "FFC3A6", right = "BFE2FF" },
		{ reach = radius + 1.4, width = 4.8, top = 1.6, left = "FF8558", right = "4FA5F7" },
		-- The lawn is lower, so a last step leads down to it.
		{ reach = radius + 5, width = 3, top = 0.35, left = "FFF1D8", right = "FFF1D8" },
	}) do
		local span = 2 * (tier.reach + tier.width / 2) * math.tan(math.pi / steps) + 0.04
		for i = 0, steps - 1 do
			local degree = (i + 0.5) * 360 / steps
			if not open(degree) then
				local hex = if i < steps / 2 then tier.right else tier.left
				local spot = base * CFrame.Angles(0, rad(degree), 0)
				local edge = if tier.top > 0.5 then round / 2 else 0
				local size = V(span, tier.top + 1.1, tier.width - edge)
				Build.part("Kerb", size, spot * C(0, (tier.top - 1.1) / 2, tier.reach + edge / 2), hex, true)
				-- A rod along the edge that faces the floor makes it round.
				if edge > 0 then
					local rim = spot * C(0, tier.top - edge, tier.reach - tier.width / 2 + edge)
					disc("KerbEdge", rim * CFrame.Angles(0, 0, math.pi / 2), round, span, hex).CastShadow = false
				end
				-- A round end where the kerb stops.
				for _, side in ipairs({ -1, 1 }) do
					if open(degree + side * 360 / steps) then
						local tip = spot * C(side * span / 2, (tier.top - 1.1) / 2 - 0.01, tier.reach)
						disc("KerbEnd", tip, tier.width, tier.top + 1.1, hex, true)
					end
				end
			end
		end
	end
	-- Few and large. They stay off the paw prints, so the way to the portals is plain.
	for _, spot in ipairs({
		{ -12, 32, 40, 14, "3D9BFF" },
		{ 23, 12, 200, 14, "FFBF1F" },
		{ -25, -22, 110, 12, "A46BF5" },
		{ 27, 80, 248, 10, "FF6FAE" },
		{ -29, 82, 75, 9, "35CFA6" },
	}) do
		Props.blot(at(spot[1] :: number, spot[2] :: number, spot[3] :: number), spot[5] :: string, spot[4] :: number)
	end
	-- A few low flowering bushes along the outside of the kerb.
	for _, bed in ipairs({ { 98, gold }, { 118, pink }, { 13, lilac } }) do
		for _, side in ipairs({ -1, 1 }) do
			local turn = base * CFrame.Angles(0, rad(side * (bed[1] :: number)), 0)
			Props.bush(turn * C(0, -0.7, radius + 9.5), 4.6, "6CC46A", bed[2] :: string)
		end
	end
end

-- Two paints, one basin: the left half is orange and the right half is blue.
local function fountain(base: CFrame)
	-- Half of it stands on the lawn, which lies a little lower than the floor.
	disc("BasinFoot", base * C(0, -0.7, 0), 26, 1.48, "F3E3C2", true, Material.Limestone)
	Build.ring("Basin", base * C(0, 0, 0), 12, 1.9, 2.3, 26, { "FFF8E8", "F3E3C2" }, true, Material.Limestone)
	Build.ring("BasinCap", base * C(0, 2.2, 0), 11.7, 2.5, 0.4, 26, { "FFFFFF" }, true)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, (i + 0.5) * math.pi / 6, 0)
		Build.slice("Paint", base * turn, 0, 12.2, math.pi / 6, 1.5 + 0.02 * (i % 2), if i < 6 then sky else coral)
	end
	disc("Stem", base * C(0, 2.4, 0), 5, 4.8, paper, true, Material.Limestone)
	for i = 0, 1 do
		local y, wide = 4.9 + i * 2.6, 11.4 - i * 5
		disc("Bowl", base * C(0, y - 0.55, 0), wide * 0.72, 0.6, "F3E3C2", true, Material.Limestone)
		disc("Bowl", base * C(0, y, 0), wide, 0.7, "FFF8E8", true, Material.Limestone)
		for k = 0, 11 do
			local tint = if k < 6 then sky else coral
			local turn = CFrame.Angles(0, (k + 0.5) * math.pi / 6, 0)
			Build.slice("Paint", base * C(0, y + 0.4, 0) * turn, 0, wide / 2 - 0.35, math.pi / 6, 0.3, tint)
			-- Thick drips over the lip.
			local drop = (1.3 + (k * 7 % 5) * 0.42) * (1 - i * 0.3)
			local lip = base * C(0, y + 0.35 - drop / 2, 0) * turn * C(0, 0, wide / 2 + 0.05)
			blob("PaintDrip", lip, V(1.25 - i * 0.4, drop + 0.7, 0.55), tint)
		end
	end
	disc("Stem", base * C(0, 6.2, 0), 2.4, 2.4, paper, false, Material.Limestone)
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side < 0 then coral else sky
		local jet =
			Build.hidden("Jet", V(1.4, 0.2, 1.4), base * C(side * 0.8, 7.9, 0) * CFrame.Angles(0, 0, rad(-side * 16)))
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
			local spout =
				Build.hidden("Spout", V(0.6, 0.2, 0.6), base * turn * C(0, 2.3, 11) * CFrame.Angles(rad(-24), 0, 0))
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
		local tint = if side < 0 then "FF9478" else "5FD3B3"
		local trail = if side < 0 then Island.trails.two else Island.trails.four
		for i = 0, 8 do
			local t = 0.06 + i * 0.105
			local spot, ahead = Island.along(trail, t), Island.along(trail, t + 0.02)
			local base = CFrame.lookAt(spot, ahead) * C(if i % 2 == 0 then 1.7 else -1.7, 0.08, 0)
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
	disc("ArrivalInk", C(0, -0.36, 68), 17, 1, ink, true)
	disc("Arrival", C(0, -0.3, 68), 16, 1, gold, true)
	disc("ArrivalPaper", C(0, -0.25, 68), 13.6, 1, paper, true)
	Build.pixels(
		"ArrivalMark",
		C(0, 0.26, 72.6) * CFrame.Angles(rad(-90), 0, 0),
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

local function spawnPoint()
	local spot = Instance.new("SpawnLocation")
	spot.Name = "Sketchbook"
	spot.Anchored = true
	spot.Transparency = 1
	spot.CanCollide = false
	spot.Size = V(10, 1, 10)
	spot.CFrame = C(0, 0.6, 68)
	spot.Neutral = true
	spot.Duration = 0
	spot.Parent = Build.root
end

Plaza.setCounts = Town.setCounts
Plaza.stepOut = Town.stepOut

function Plaza.build(join: (Player, number) -> (), menu: (Player, string, string?) -> ())
	Props.light()
	Island.build()
	Props.landscape()
	floor()
	-- Out of the middle, so the floor stays open.
	fountain(at(-70, 80))
	trails()
	Hall.build()
	Gallery.build()
	-- The winners of the week are the first thing seen on arrival.
	Decor.stage(Layout.podium)
	Town.portal(2, at(-64, -4, 34), { hex = coral, dark = "E8503A", light = "FFD0A0" }, join)
	Town.portal(4, at(64, -4, -34), { hex = mint, dark = "169B72", light = "B4FAE0" }, join)
	Town.house(
		at(-117, -6, 66),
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
		at(117, -6, -66),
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
	Town.easel(at(-66, -78, 23), coral)
	Town.easel(at(66, -78, -23), sky)
	-- On the edge of the floor, to the right of the arrival mat.
	Showcase.build(at(70, 80, -98), function(player, id)
		menu(player, "try", id)
	end)
	QuizCorner.build()
	Art.build()
	Coast.build()
	spawnPoint()
	-- Clients keep their loading cover until most of these have arrived.
	Build.root:SetAttribute("Pieces", #Build.root:GetDescendants())
	Build.root.Parent = workspace
end

return Plaza
