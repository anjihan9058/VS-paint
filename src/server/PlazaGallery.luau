--!strict
-- Frames for drawings. Inside the Hall of Fame: the week's four on the ground floor and a second floor with the
-- most recommended ones. Beside the lobby: a round gallery where everybody sees their own works.
-- The frames are empty here. Clients draw on them, see ExhibitController.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Layout = require(Shared.ExhibitLayout)
local Build = require(script.Parent.Build)
local Decor = require(script.Parent.GalleryDecor)
local Props = require(script.Parent.PlazaProps)
local Gallery = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc = Build.part, Build.disc
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"
local stone, trim, navy = "DCCBAA", "FFF8E8", "2E2B52"
local carpet, velvet = "D23F5B", "A92F49"
local ground, upper = Layout.ground, Layout.upper

-- `cf` is the middle of the picture and faces the viewer with +Z.
local function frame(set: string, index: number, cf: CFrame, w: number, h: number, hex: string)
	part("ArtEdge", V(w + 1.7, h + 1.7, 0.4), cf * C(0, 0, -0.32), ink)
	part("ArtFrame", V(w + 1.2, h + 1.2, 0.5), cf * C(0, 0, -0.18), hex, false, Material.Metal)
	local sheet = part("ArtSheet", V(w, h, 0.2), cf * C(0, 0, 0.1), paper)
	sheet:SetAttribute("Set", set)
	sheet:SetAttribute("Index", index)
	-- A click detector lets a thumb that starts on a picture still turn the camera. A button would not.
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 46
	click.Parent = sheet
	Build.tag(sheet, "HalfDrawExhibit")
	if set ~= "mine" then
		Decor.frame(cf, w, h)
	end
end

local function lamp(cf: CFrame, range: number, brightness: number)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFE6B8")
	glow.Range = range
	glow.Brightness = brightness
	glow.Parent = Build.hidden("GalleryLight", V(1, 1, 1), cf)
end

-- Posts and a rail between two points on the same floor.
local function railing(from: Vector3, to: Vector3)
	local up = Vector3.yAxis
	Build.bar("GalleryRail", from + up * 3.3, to + up * 3.3, 0.8, 0.5, gold, true, Material.Metal)
	Build.bar("GalleryRail", from + up * 0.3, to + up * 0.3, 0.7, 0.6, trim, true)
	local count = math.max(1, math.round((to - from).Magnitude / 2.6))
	for i = 0, count do
		disc("GalleryPost", C(from:Lerp(to, i / count) + up * 1.8), 0.5, 2.7, trim)
	end
	-- Nobody slips through between the posts or hops over by accident.
	local wall = Build.bar("GalleryGuard", from + up * 2.4, to + up * 2.4, 0.4, 4.8, trim, true)
	wall.Transparency = 1
	wall.CastShadow = false
	wall.CanQuery = false
end

-- Second floor ---------------------------------------------------------------------------------------

local room = Layout.hall
local well, inner, wall = room.well, room.stairs, room.wall
local front, back, rim = room.front, room.back, room.rim
-- The corner columns stand on wide feet in front of the stairs, so the stairs start well behind those.
local stairTop, stairFoot = room.head, room.foot
local wood = "C9955F"

local function plate(x0: number, x1: number, z0: number, z1: number)
	local spot = C((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local w, d = math.abs(x1 - x0), math.abs(z1 - z0)
	part("UpperFloor", V(w, 0.2, d), spot * C(0, upper - 0.1, 0), wood, true)
	part("UpperBeam", V(w, 0.9, d), spot * C(0, upper - 0.65, 0), stone, true)
end

-- The painted edge of the floor, with gold lines. `cf` is on the edge at floor height and faces out with +Z.
local function edging(cf: CFrame, width: number, text: string?)
	part("UpperFace", V(width, 2, 0.5), cf * C(0, -0.9, 0), navy, true)
	for _, y in ipairs({ -1.95, 0.12 }) do
		part("UpperLine", V(width, 0.3, 0.7), cf * C(0, y, 0), gold, false, Material.Metal)
	end
	if text then
		local sign = part("UpperSign", V(math.min(width - 1, 17), 1.6, 0.1), cf * C(0, -0.9, 0.3), navy)
		Build.label(sign, Build.back, text, "FFD75E", 0.02)
	end
end

local function upstairs()
	plate(-well, well, rim, back)
	for _, side in ipairs({ -1, 1 }) do
		local turn = CFrame.Angles(0, -side * math.pi / 2, 0)
		plate(side * well, side * inner, front, back)
		plate(side * inner, side * wall, stairTop, back)
		-- A runner leads from the front to the back wall.
		local long = front - rim + 4
		part("UpperRunner", V(5, 0.06, long), C(side * 27, upper + 0.03, front - long / 2), carpet)
		for _, edge in ipairs({ -1, 1 }) do
			local spot = C(side * 27 + edge * 2.35, upper + 0.04, front - long / 2)
			part("UpperRunnerEdge", V(0.35, 0.08, long), spot, gold)
		end
		railing(V(side * inner, upper, front - 0.4), V(side * inner, upper, stairTop))
		railing(V(side * well, upper, front - 0.4), V(side * well, upper, rim))
		railing(V(side * well, upper, front - 0.4), V(side * inner, upper, front - 0.4))
		edging(C(side * (well + inner) / 2, upper, front + 0.1), inner - well + 0.4, "2층 인기 그림")
		edging(C(side * (well - 0.1), upper, (front + rim) / 2) * turn, front - rim)
		-- Crayons hold up the floor around the open middle.
		for i, z in ipairs({ front - 3, rim }) do
			local hex = ({ coral, mint, sky, lilac })[if side < 0 then i else i + 2]
			local foot = C(side * (well + 0.9), ground, z)
			disc("CrayonFoot", foot * C(0, 0.35, 0), 3.2, 0.7, gold, true, Material.Metal)
			disc("CrayonPost", foot * C(0, 6, 0), 2.1, 12, hex, true)
			disc("CrayonBand", foot * C(0, 2.6, 0), 2.2, 0.8, ink)
			disc("CrayonBand", foot * C(0, 10.4, 0), 2.2, 0.8, ink)
		end
	end
	railing(V(-well, upper, rim), V(well, upper, rim))
	edging(C(0, upper, rim + 0.1), well * 2, "역대 인기 그림")
end

local function stair(side: number)
	local x = side * (inner + wall) / 2
	local width = wall - inner
	local rise, run = upper - ground, stairFoot - stairTop
	local steps = 14
	local tall, deep = rise / steps, run / steps
	local middle = C(x, ground + rise / 2, (stairFoot + stairTop) / 2) * CFrame.Angles(0, math.pi, 0)
	-- Walkers use the smooth slope. The steps are only for the eye.
	local slope = Build.wedge("StairRamp", V(width, rise, run), middle, stone, true)
	slope.Transparency = 1
	slope.CastShadow = false
	Build.wedge("StairBody", V(width, rise - 0.7, run), middle * C(0, -0.35, 0), stone, false, Material.Limestone)
	for i = 1, steps do
		local z = stairFoot - (i - 0.5) * deep
		local y = ground + i * tall
		part("StairStep", V(width, tall, deep), C(x, y - tall / 2, z), if i % 2 == 0 then trim else stone)
		part("StairCarpet", V(4.6, 0.06, deep), C(x, y + 0.03, z), carpet, false, Material.Fabric)
		part("StairCarpet", V(4.6, tall, 0.06), C(x, y - tall / 2, z + deep / 2 + 0.03), velvet, false, Material.Fabric)
	end
	-- A rail on the open side, following the slope.
	local edge = side * (inner + 0.2)
	local low, high = V(edge, ground + 3.3, stairFoot), V(edge, upper + 3.3, stairTop)
	Build.bar("GalleryRail", low, high, 0.6, 0.5, gold, true, Material.Metal)
	for i = 0, 7 do
		disc("GalleryPost", C(low:Lerp(high, i / 7) - V(0, 1.65, 0)), 0.5, 3.3, trim)
	end
	-- The foot of the stair is marked by a sign on a pencil, beside the rail and out of the way in.
	local post = C(side * (inner - 1.4), ground, stairFoot - 1.2)
	Build.pencil(post, if side < 0 then coral else sky, 0.8, 7.4)
	part("StairSignEdge", V(6.4, 2.6, 0.3), post * C(-side * 1.2, 5.4, 0.45), ink)
	local face = part("StairSign", V(6, 2.2, 0.1), post * C(-side * 1.2, 5.4, 0.66), gold)
	Build.label(face, Build.back, "2층 전시 ▲", ink, 0.06)
end

local function hall()
	upstairs()
	stair(-1)
	stair(1)
	Decor.hall()
	-- Six pictures of the week, on both sides of their sign.
	local tints = { coral, gold, mint, sky, lilac, pink }
	for i, x in ipairs({ -13.6, 13.6, -25, 25, -36.4, 36.4 }) do
		frame("week", i, C(x, 13.3, back + 0.45), 9.2, 8.6, tints[i])
	end
	local spot = C(0, 14.6, back + 0.2)
	part("WallSignEdge", V(14.6, 5, 0.3), spot, coral, false, Material.Metal)
	for i, text in ipairs({ "이번 주", "인기 그림" }) do
		local face = part("WallSign", V(14, 2.3, 0.1), spot * C(0, 3.4 - i * 2.25, 0.2), navy)
		Build.label(face, Build.back, text, "FFFFFF", 0.04)
	end
	-- Nine of all time upstairs. The first hangs in the middle of the back wall and shows from the way in.
	frame("best", 1, C(0, 29.8, back + 0.5), 17, 11.4, "FFC83D")
	frame("best", 2, C(-22.4, 29.2, back + 0.5), 14, 10.4, "D5DCEA")
	frame("best", 3, C(22.4, 29.2, back + 0.5), 14, 10.4, "E3A06B")
	for i, z in ipairs({ -118.4, -103.6, -88.8 }) do
		for k, side in ipairs({ -1, 1 }) do
			local place = C(side * (wall - 0.45), 29.2, z) * CFrame.Angles(0, -side * math.pi / 2, 0)
			frame("best", 1 + i * 2 + k, place, 12.4, 10.2, tints[(i * 2 + k) % 6 + 1])
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		lamp(C(side * 27, 17.4, -100), 30, 0.45)
		lamp(C(side * 27, 33, -104), 36, 0.5)
		-- Somewhere to sit and look: upstairs at the side walls, downstairs at the winners.
		Props.bench(C(side * 32, upper, -96) * CFrame.Angles(0, side * math.pi / 2, 0), if side < 0 then coral else sky)
		Props.bench(
			C(side * 27, ground, -97) * CFrame.Angles(0, -side * math.pi / 2, 0),
			if side < 0 then gold else mint
		)
	end
end

-- Round gallery --------------------------------------------------------------------------------------

local function round()
	local r = Layout.ring
	local base = C(r.x, 0, r.z) * CFrame.Angles(0, rad(r.yaw), 0)
	disc("RingFloor", base * C(0, -1, 0), r.radius * 2, 2, "86CAF8", true)
	disc("RingFloorMiddle", base * C(0, -0.96, 0), r.wall * 2 - 3, 2, "FFE7BE", true)
	part("RingWay", V(15, 1.4, 11), base * C(0, -0.74, r.radius + 2.5), "86CAF8", true)
	Build.ring("RingKerb", base * C(0, -0.6, 0), r.radius - 0.6, 2.4, 1.3, 40, { "4FA5F7" }, true, nil, function(d)
		return d > 34 and d < 180
	end)
	Build.ring("RingKerb", base * C(0, -0.6, 0), r.radius - 0.6, 2.4, 1.3, 40, { "FF8558" }, true, nil, function(d)
		return d >= 180 and d < 326
	end)
	-- Eleven boards in crayon colours between twelve pencils.
	local step = (360 - r.open * 2) / r.panels
	local wide = 2 * r.wall * math.tan(rad(step / 2))
	local tints = { coral, gold, mint, sky, lilac, pink }
	local pale = { "FFD9CD", "FFEFC4", "CFF3E8", "D3E8FF", "E7DBFF", "FFDDEA" }
	for i = 1, r.panels do
		local angle = Layout.panelAngle(i)
		local place = math.round((angle - r.open) / step + 0.5)
		local tint = (place - 1) % #tints + 1
		local spot = base * CFrame.Angles(0, rad(angle), 0) * C(0, 0, r.wall) * CFrame.Angles(0, math.pi, 0)
		part("RingBoard", V(wide - 0.6, 14, 0.7), spot * C(0, 7.2, -0.6), pale[tint], true)
		part("RingBoardFoot", V(wide - 0.4, 1.2, 1.1), spot * C(0, 0.6, -0.6), tints[tint], true)
		part("RingBoardCap", V(wide - 0.4, 0.8, 1.1), spot * C(0, 14.4, -0.6), tints[tint])
		frame("mine", i, spot * C(0, 7.6, 0.2), 8.9, 11, tints[tint])
		Decor.awning(spot, wide, tints[tint])
		-- The way round passes behind the boards too, so every other back is painted.
		if i % 2 == 0 then
			Build.pixels(
				"RingMark",
				spot * C(0, 5, -1) * CFrame.Angles(0, math.pi, 0),
				({
					{ ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." },
					{ "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#." },
					{ ".....##", "....###", "...###.", ".#.##..", "###....", "##....." },
				})[place % 3 + 1],
				0.8,
				{ ["#"] = tints[tint] },
				function()
					return 0.16
				end
			)
		end
	end
	for i = 0, r.panels do
		local angle = rad(r.open + i * step)
		local tall = if i == 0 or i == r.panels then 19 else 15.4
		Build.pencil(base * CFrame.Angles(0, angle, 0) * C(0, 0, r.wall + 0.7), tints[i % 6 + 1], 1.7, tall)
	end
	-- The sign spans the entrance between the two tall pencils.
	local reach = math.sin(rad(r.open)) * (r.wall + 0.7)
	local sign = base * C(0, 16.4, math.cos(rad(r.open)) * (r.wall + 0.7))
	part("RingBeam", V(reach * 2, 0.9, 0.9), sign, "B9783F", true, Material.Wood)
	part("RingSignEdge", V(17.8, 5, 1.2), sign, gold, false, Material.Metal)
	for _, face in ipairs({ 1, -1 }) do
		local plaque = part("RingSign", V(16.6, 3.8, 0.1), sign * C(0, 0, face * 0.64), "7B4FD6")
		Build.label(
			plaque,
			if face > 0 then Build.back else Enum.NormalId.Front,
			"내 작품 전시장",
			"FFFFFF",
			0.06
		)
	end
	-- A round seat in the middle, like the lid of a paint tin.
	disc("RingSeat", base * C(0, 0.75, 0), 6.4, 1.5, "E9EDF5", true, Material.Metal)
	disc("RingSeatRim", base * C(0, 1.5, 0), 6.9, 0.3, "C4CBDA", true, Material.Metal)
	disc("RingSeatPaint", base * C(0, 1.62, 0), 6, 0.2, pink, true)
	for i, hex in ipairs({ coral, gold, mint, sky, lilac }) do
		local spot = base * CFrame.Angles(0, i * math.pi * 0.4, 0) * C(0, 1.7, 1.5)
		Build.blob("RingSeatDab", spot, V(1.6, 0.34, 1.4), hex)
	end
	Decor.round(base, step)
	local anchor = Build.hidden("RingStart", V(1, 1, 1), sign * C(0, 5, 0))
	anchor:SetAttribute("Sign", "내 작품 보기")
	Build.tag(anchor, "HalfDrawStart")
end

function Gallery.build()
	hall()
	round()
end

return Gallery
