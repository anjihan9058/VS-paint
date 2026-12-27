--!strict
-- Sketchbook island. The floor is y = 0 and players arrive at the south edge looking north (-Z).
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Plaza = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local part, disc, blob, animate, at = Build.part, Build.disc, Build.blob, Build.animate, Build.at
local Back = Enum.NormalId.Back
local Wood = Enum.Material.WoodPlanks
local ink, paper, gold, coral, mint, lilac = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE", "B48CF2"
local counts: { [number]: TextLabel } = {}

local function floor()
	disc("Kerb", C(0, -0.35, 0), 104, 1.1, "A9774B", true)
	disc("Floor", C(0, -0.25, 0), 101, 1, "DDBF90", true, Enum.Material.Pavement)
	disc("FloorRing", C(0, 0.02, 0), 76, 0.5, "C99F6C", true)
	disc("FloorInner", C(0, 0.04, 0), 73.5, 0.5, "E6CC9F", true, Enum.Material.Pavement)
	-- Paint trails lead from the arrival mat to each portal.
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side == -1 then coral else mint
		for i = 0, 6 do
			local t = i / 6
			local x = side * (3 + 15.2 * t ^ 1.25)
			local z = 21 - 27 * t
			disc("Trail", C(x, 0.31 + (i % 2) * 0.015, z), 3.3 - (i % 3) * 0.55, 0.08, tint)
			disc("Trail", C(x + side * 1.5, 0.32, z - 1.9), 1.1, 0.08, tint)
		end
	end
	disc("ArrivalInk", C(0, 0.22, 27), 13.4, 0.3, ink, true)
	disc("Arrival", C(0, 0.27, 27), 12.6, 0.3, gold, true)
	disc("ArrivalPaper", C(0, 0.31, 27), 10.4, 0.3, paper, true)
end

-- The cat statue is pixel art given depth. One hop animation is shared by every strip.
local function mascot()
	local pixels = {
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
	local colors: { [string]: string } = {
		["#"] = ink,
		a = "FF9A52",
		b = "76B4FF",
		r = "F0564E",
		w = "FFF4DA",
		c = "FF7F90",
		y = gold,
	}
	local base = C(0, 0, -4)
	disc("PlinthStep", base * C(0, 0.55, 0), 15, 0.7, "B98A5E", true)
	disc("PlinthPool", base * C(0, 1, 0), 13.6, 0.6, paper, true)
	disc("PlinthPaint", base * C(0, 1.2, 0), 12.4, 0.3, "5AA9F7", true)
	disc("Plinth", base * C(0, 1.9, 0), 7.6, 1.6, ink, true)
	disc("PlinthTop", base * C(0, 2.75, 0), 7.2, 0.3, gold, true)
	for i = 0, 5 do
		local a = i * math.pi / 3
		Build.pencil(
			base * C(math.sin(a) * 6.9, 0.8, math.cos(a) * 6.9),
			({ coral, gold, mint, "5AA9F7", lilac, "FF8FB8" })[i + 1],
			0.9,
			1.7
		)
	end
	local u = 0.4
	for row, line in ipairs(pixels) do
		local col = 1
		while col <= #line do
			local first = col
			local symbol = string.sub(line, first, first)
			repeat
				col += 1
			until col > #line or string.sub(line, col, col) ~= symbol
			local tint = colors[symbol]
			if tint then
				local x = (first - 1 + (col - first) / 2 - #line / 2) * u
				local y = 2.95 + (#pixels - row + 0.5) * u
				local depth = if row >= 5 and row <= 11 then 2.6 else 2
				animate(part("Mascot", V((col - first) * u, u, depth), base * C(x, y, 0), tint), "bounce", 0)
			end
		end
	end
end

local function portal(mode: number, x: number, hex: string, join: (Player, number) -> ())
	local base = at(x, -14, if x < 0 then 24 else -24)
	disc("PortalStep", base * C(0, 0.4, 0), 19, 0.8, ink, true)
	disc("PortalPad", base * C(0, 0.6, 0), 18, 0.8, hex, true)
	disc("PortalFloor", base * C(0, 0.72, 0), 14.6, 0.7, paper, true)
	for _, side in ipairs({ -1, 1 }) do
		Build.pencil(base * C(side * 6.9, 0.9, 0), hex, 2.3, 14)
	end
	-- Sign board between the two giant pencils.
	part("SignEdge", V(16.6, 4.7, 1.5), base * C(0, 13.7, 0.5), ink, true)
	local sign = part("SignFace", V(15.8, 3.9, 0.3), base * C(0, 13.7, 1.3), hex)
	Build.label(sign, Back, tostring(mode) .. "인 플레이", "FFFFFF", 0.08)
	local plate = part("CountEdge", V(8.2, 2.1, 0.7), base * C(0, 10.6, 1), ink)
	local face = part("Count", V(7.6, 1.5, 0.2), base * C(0, 10.6, 1.4), gold)
	plate.CastShadow = false
	counts[mode] = Build.label(face, Back, "0 / " .. mode .. " 대기", ink, 0.06)
	-- The torn page in the doorway shows how the drawing is divided.
	local gap = 0.5
	local rows = if mode == 2 then 1 else 2
	local w, h = 4.6, if mode == 2 then 7.2 else 3.4
	for i = 0, mode - 1 do
		local px = (i % 2 - 0.5) * (w + gap)
		local py = if rows == 1 then 5.1 else 7 - math.floor(i / 2) * (h + gap)
		local spot = base * C(px, py, -0.2)
		local sheet = part("Page", V(w, h, 0.25), spot, if i == 0 then gold else "FFFFFF")
		sheet.Material = Enum.Material.Neon
		sheet.Transparency = 0.22
		sheet.CastShadow = false
		Build.label(sheet, Back, if i == 0 then "나" else "?", ink, 0.22)
		animate(sheet, "sway", i * 1.4)
	end
	local anchor = part("Join", V(1, 1, 1), base * C(0, 3, 2.5), paper)
	anchor.Transparency = 1
	Build.prompt(anchor, tostring(mode) .. "인 참가", 11, function(player)
		join(player, mode)
	end)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(Color3.fromHex(hex), Color3.fromHex(paper))
	sparkle.LightEmission = 0.5
	sparkle.Rate = 14
	sparkle.Lifetime = NumberRange.new(1.8, 3)
	sparkle.Speed = NumberRange.new(2, 4)
	sparkle.EmissionDirection = Enum.NormalId.Top
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	local field = part("Sparkles", V(11, 0.1, 6), base * C(0, 1.2, 0), paper)
	field.Transparency = 1
	sparkle.Parent = field
end

local function robot(mode: number, x: number, hex: string, bots: (Player, number) -> ())
	local base = at(x, -7, if x < 0 then 38 else -38)
	disc("BotPad", base * C(0, 0.35, 0), 9.4, 0.7, ink, true)
	disc("BotPadTop", base * C(0, 0.5, 0), 8.6, 0.7, lilac, true)
	for _, side in ipairs({ -1, 1 }) do
		part("BotFoot", V(1.5, 0.8, 2.2), base * C(side * 1.15, 1.2, 0.2), ink, true)
		disc("BotLeg", base * C(side * 1.15, 1.9, 0), 0.8, 1.2, "C9CFDD")
		blob("BotShoulder", base * C(side * 2.55, 4.5, 0), V(1.3, 1.3, 1.3), ink)
		disc("BotArm", base * C(side * 3, 3.6, 0.7) * CFrame.Angles(rad(-48), 0, 0), 0.75, 2.2, "C9CFDD")
	end
	part("BotBody", V(4.2, 3.2, 3), base * C(0, 3.9, 0), "EEF1F8", true)
	disc("BotNeck", base * C(0, 5.7, 0), 1.6, 0.6, ink)
	part("BotHead", V(5.4, 3.7, 3.8), base * C(0, 7.8, 0), "EEF1F8", true)
	part("BotVisor", V(4.6, 2.7, 0.2), base * C(0, 7.8, 1.95), ink)
	for _, side in ipairs({ -1, 1 }) do
		local eye = blob("BotEye", base * C(side * 1.1, 8.05, 2.05), V(0.85, 1.1, 0.2), "7CF3D6")
		eye.Material = Enum.Material.Neon
		disc("BotEar", base * C(side * 2.9, 7.8, 0) * CFrame.Angles(0, 0, rad(90)), 1.7, 0.7, hex)
	end
	part("BotSmile", V(1.3, 0.24, 0.12), base * C(0, 7.05, 2.08), "7CF3D6").Material = Enum.Material.Neon
	disc("BotAntenna", base * C(0, 10.2, 0), 0.25, 1.4, ink)
	animate(blob("BotBulb", base * C(0, 11.1, 0), V(1.1, 1.1, 1.1), hex), "bounce", mode)
	-- It holds its own sign.
	part("BotSignEdge", V(7.4, 2.7, 0.35), base * C(0, 3.5, 2.5), ink)
	local sign = part("BotSign", V(6.9, 2.2, 0.15), base * C(0, 3.5, 2.72), paper)
	Build.label(sign, Back, "봇이랑 " .. mode .. "인", ink, 0.1)
	Build.prompt(sign, "봇이랑 " .. mode .. "인 시작", 9, function(player)
		bots(player, mode)
	end)
end

-- Market stall with a striped awning. `face` is the counter sign.
local function stall(base: CFrame, caption: string, hex: string, stock: (CFrame) -> (), open: (Player) -> ())
	part("StallFloor", V(17, 0.7, 11), base * C(0, 0.35, 0), "A9774B", true, Wood)
	part("StallWall", V(16, 9, 0.7), base * C(0, 5, -4.6), "F3DDB4", true, Wood)
	for _, side in ipairs({ -1, 1 }) do
		part("StallSide", V(0.7, 9, 5), base * C(side * 7.7, 5, -2.2), "E8CC9B", true, Wood)
		part("StallPost", V(0.8, 9.6, 0.8), base * C(side * 7.7, 5.2, 4.4), ink, true)
	end
	part("Counter", V(14.4, 3.2, 1.8), base * C(0, 2.2, 3.4), "C48A58", true, Wood)
	part("CounterTop", V(15.2, 0.5, 2.6), base * C(0, 4, 3.4), "F6E3BE", true)
	for i = 0, 7 do
		local x = -7.7 + i * 2.2
		local tint = if i % 2 == 0 then hex else "FFFFFF"
		part("Awning", V(2.2, 0.35, 11.6), base * C(x, 10.6, 0.3) * CFrame.Angles(rad(12), 0, 0), tint, true)
		disc("AwningTip", base * C(x, 9.05, 6.05) * CFrame.Angles(rad(90), 0, 0), 2.2, 0.35, tint)
	end
	part("StallSignEdge", V(12.4, 3.4, 0.7), base * C(0, 13.2, 4.2), ink)
	local sign = part("StallSign", V(11.7, 2.7, 0.2), base * C(0, 13.2, 4.62), paper)
	Build.label(sign, Back, caption, ink, 0.08)
	for _, side in ipairs({ -1, 1 }) do
		part("SignPole", V(0.4, 2.6, 0.4), base * C(side * 5, 11, 3.9), ink)
	end
	stock(base)
	local anchor = part("StallPrompt", V(1, 1, 1), base * C(0, 4, 5.4), paper)
	anchor.Transparency = 1
	Build.prompt(anchor, caption .. " 열기", 11, open)
end

local function pictures(base: CFrame)
	for i, tint in ipairs({ "FFB347", "7FC8F8", "B7E27A" }) do
		local spot = base * C(-4.6 + (i - 1) * 4.6, 6.2, -4.1)
		part("PictureEdge", V(3.7, 3.7, 0.25), spot, ink)
		part("Picture", V(3.1, 3.1, 0.12), spot * C(0, 0, 0.16), "FFFFFF")
		blob("PictureShape", spot * C(0, -0.1, 0.24), V(1.9, 1.7, 0.12), tint)
		for _, side in ipairs({ -1, 1 }) do
			blob("PictureEar", spot * C(side * 0.6, 0.75, 0.24), V(0.7, 0.8, 0.12), tint)
			blob("PictureEye", spot * C(side * 0.36, 0, 0.32), V(0.22, 0.3, 0.08), ink)
		end
	end
	part("OpenBook", V(3.4, 0.2, 2), base * C(0, 4.4, 3.4), "FFFFFF")
	part("BookSpine", V(0.16, 0.24, 2), base * C(0, 4.42, 3.4), coral)
end

local function paints(base: CFrame)
	part("ShelfBoard", V(13, 0.35, 1.4), base * C(0, 5.4, -3.7), "A9774B", false, Wood)
	for i, tint in ipairs({ coral, gold, mint, "5AA9F7", lilac, "FF8FB8" }) do
		disc("Pot", base * C(-7 + i * 2, 6.3, -3.7), 1.3, 1.5, tint)
		disc("PotLid", base * C(-7 + i * 2, 7.15, -3.7), 1.4, 0.3, ink)
	end
	for i, tint in ipairs({ "5AA9F7", coral, gold }) do
		Props.bucket(base * C(-6.4 + i * 3.2, 4.25, 3.4), tint, 1.5)
	end
end

local function canvas(name: string, size: Vector3, cf: CFrame, mode: string): Part
	local sheet = part(name, size, cf, "FFFFFF")
	sheet:SetAttribute("Show", mode)
	Build.tag(sheet, "HalfDrawCanvas")
	return sheet
end

-- The big easel plays example rounds so newcomers see the idea before joining.
local function stage()
	local base = C(0, 0, -39)
	disc("StageStep", base * C(0, 0.4, 3), 38, 0.8, "A9774B", true)
	disc("Stage", base * C(0, 0.75, 3), 36, 0.9, "C9905C", true, Wood)
	for _, side in ipairs({ -1, 1 }) do
		part(
			"EaselLeg",
			V(1.7, 37, 1.7),
			base * C(side * 11.5, 17.6, -1.6) * CFrame.Angles(0, 0, rad(side * 6)),
			"9A6545",
			true
		)
	end
	part("EaselBack", V(1.7, 36, 1.7), base * C(0, 16.5, -6) * CFrame.Angles(rad(14), 0, 0), "865539", true)
	part("EaselShelf", V(30, 1.3, 4), base * C(0, 6, 0.4), "865539", true)
	part("FrameEdge", V(27.4, 27.4, 1.2), base * C(0, 20.2, -0.2), ink, true)
	part("Frame", V(26.4, 26.4, 1.2), base * C(0, 20.2, 0), gold)
	canvas("BigCanvas", V(23.4, 23.4, 0.3), base * C(0, 20.2, 0.6), "split")
	part("TitleEdge", V(25.4, 6, 1.3), base * C(0, 36.6, 0), ink)
	local title = part("Title", V(24.4, 5, 0.3), base * C(0, 36.6, 0.7), paper)
	local text = Build.label(title, Back, "HALF DRAW", coral, 0.06)
	text.Font = Enum.Font.FredokaOne
	for i, tint in ipairs({ coral, gold, mint, "5AA9F7" }) do
		Props.crayon(base * C(-9 + i * 1.7, 7.4, 1.6) * CFrame.Angles(0, 0, rad(90)), tint, 1.4)
	end
	Props.bucket(base * C(-14.5, 1.2, 7), coral, 4.4)
	Props.bucket(base * C(-10.4, 1.2, 9.4), gold, 3.4)
	Props.bucket(base * C(14.5, 1.2, 7), mint, 4.4)
	Props.bucket(base * C(10.4, 1.2, 9.4), "5AA9F7", 3.4)
end

local function smallEasel(base: CFrame)
	for _, side in ipairs({ -1, 1 }) do
		part(
			"Tripod",
			V(0.5, 10, 0.5),
			base * C(side * 1.9, 4.8, -0.5) * CFrame.Angles(0, 0, rad(side * 9)),
			"9A6545",
			true
		)
	end
	part("Tripod", V(0.5, 9.8, 0.5), base * C(0, 4.6, -2) * CFrame.Angles(rad(16), 0, 0), "865539")
	part("Ledge", V(6.8, 0.45, 1.3), base * C(0, 2.9, 0.1), "865539")
	part("SmallFrame", V(6.9, 6.9, 0.4), base * C(0, 6.5, -0.1), ink)
	canvas("SmallCanvas", V(6.2, 6.2, 0.2), base * C(0, 6.5, 0.2), "whole")
end

local function decorate()
	for _, angle in ipairs({ 32, 62, 98, 128, 157 }) do
		for _, side in ipairs({ -1, 1 }) do
			local a = rad(180 - angle * side)
			Props.lamp(at(math.sin(a) * 47.5, math.cos(a) * 47.5))
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		smallEasel(at(side * 27, 31, -side * 125))
		smallEasel(at(side * 34, -23, -side * 30))
		Props.bench(at(side * 20, 38.5, 180 - side * 28), if side == 1 then "57BFA4" else "F28C6C")
		Props.bench(at(side * 43.5, -8, -side * 84), if side == 1 then "F2BD4B" else "8FA8F0")
	end
	Props.splat(at(-30, 6), "FF8FB8", 4.4)
	Props.splat(at(29, 5), gold, 4)
	Props.splat(at(-13, 33), "5AA9F7", 3.6)
	Props.splat(at(14, 32), lilac, 3.8)
	Props.splat(at(-5, -22), gold, 4.2)
	Props.splat(at(7, -20), "FF8FB8", 3.4)
	Props.bucket(at(-36, 20), "FF8FB8", 3, true)
	Props.bucket(at(37, 21), lilac, 3, true)
	-- Bunting from the stage to the outer lamps.
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 13 do
			local t = (i + 0.5) / 14
			local x = side * (13 + 30 * t)
			local z = -39 + 12 * t
			local y = 32 - 20 * t - math.sin(t * math.pi) * 5
			local tint = ({ coral, gold, mint, "5AA9F7", lilac })[i % 5 + 1]
			local flag = part("Flag", V(1.5, 1.5, 0.14), C(x, y, z) * CFrame.Angles(0, rad(-side * 22), rad(45)), tint)
			flag.CastShadow = false
		end
	end
end

local function spawnPoint()
	local spot = Instance.new("SpawnLocation")
	spot.Name = "Sketchbook"
	spot.Anchored = true
	spot.Transparency = 1
	spot.CanCollide = false
	spot.Size = V(8, 1, 8)
	spot.CFrame = C(0, 0.6, 27)
	spot.Neutral = true
	spot.Duration = 0
	spot.Parent = Build.root
end

function Plaza.setCounts(two: number, four: number)
	counts[2].Text = tostring(two) .. " / 2 대기"
	counts[4].Text = tostring(four) .. " / 4 대기"
end

function Plaza.build(join: (Player, number) -> (), menu: (Player, string) -> (), bots: (Player, number) -> ())
	Props.light()
	Props.landscape()
	floor()
	stage()
	mascot()
	portal(2, -20, coral, join)
	portal(4, 20, mint, join)
	robot(2, -34, coral, bots)
	robot(4, 34, mint, bots)
	stall(at(-40, 9.5, 82), "내 작품", "FF8FB8", pictures, function(player)
		menu(player, "works")
	end)
	stall(at(40, 9.5, -82), "상점", "FFC845", paints, function(player)
		menu(player, "shop")
	end)
	decorate()
	spawnPoint()
	Build.root.Parent = workspace
end

return Plaza
