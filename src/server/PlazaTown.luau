--!strict
-- Things players walk up to: portals, robots, shop houses and picture easels.
local Players = game:GetService("Players")
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Town = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local Back = Build.back
local part, disc, ball, blob, animate = Build.part, Build.disc, Build.ball, Build.blob, Build.animate
local ink, paper, gold, coral, mint = "34304F", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"
local counts: { [number]: TextLabel } = {}

function Town.setCounts(two: number, four: number)
	counts[2].Text = tostring(two) .. " / 2 대기"
	counts[4].Text = tostring(four) .. " / 4 대기"
end

type Look = { hex: string, dark: string, light: string }

-- Walking into the ring joins, so nobody has to aim for a small button on a phone. It fires on the way in only:
-- after a round or a cancelled wait, the player first has to step out again.
local function doorway(base: CFrame, enter: (Player) -> ())
	local inside: { [Player]: boolean } = {}
	Players.PlayerRemoving:Connect(function(player)
		inside[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			for _, player in ipairs(Players:GetPlayers()) do
				local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local within = false
				if body and body:IsA("BasePart") then
					local spot = base:PointToObjectSpace(body.Position)
					within = math.abs(spot.X) < 6.5 and math.abs(spot.Z) < 2.4 and spot.Y > 0 and spot.Y < 14
				end
				local before = inside[player]
				inside[player] = within or nil
				if within and not before then
					task.spawn(enter, player)
				end
			end
		end
	end)
end

function Town.portal(mode: number, base: CFrame, look: Look, join: (Player, number) -> ())
	disc("PortalStep", base * C(0, 0.1, 0), 26, 1, "EADCC0", true, Material.Limestone)
	disc("PortalStep", base * C(0, 0.6, 0), 23.5, 1, look.hex, true)
	disc("PortalFloor", base * C(0, 0.9, 0), 20.5, 1, paper, true)
	-- Upright ring with paint swirling inside it.
	local hub = base * C(0, 11, 0)
	Build.arc("PortalRing", hub, 8.9, 2.3, 2.8, 0, 360, 24, { look.hex, look.hex, paper })
	Build.arc("PortalEdge", hub, 7.7, 0.5, 3.2, 0, 360, 24, { gold }, Material.Metal)
	for _, p in ipairs(Build.arc("PortalGlow", hub, 7.3, 0.4, 1.2, 0, 360, 28, { look.light }, Material.Neon)) do
		p.CastShadow = false
	end
	local pool = disc("PortalPool", hub * CFrame.Angles(math.pi / 2, 0, 0), 14.4, 0.3, look.dark, false, Material.Neon)
	pool.Transparency = 0.35
	pool.CastShadow = false
	for arm = 0, 3 do
		for i = 1, 6 do
			local turn = hub * CFrame.Angles(0, 0, arm * math.pi / 2 + i * 0.42)
			local size = 0.7 + i * 0.34
			local puff = blob("PortalSwirl", turn * C(0, i * 1.06, 0.1), V(size * 1.5, size, 0.24), look.light)
			puff.Material = Material.Neon
			puff.Transparency = 0.12 + i * 0.07
			puff.CastShadow = false
			animate(puff, "spin", 0, hub)
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		Build.pencil(base * C(side * 12, 0.4, 0), look.hex, 2.5, 14.5)
		Props.bucket(base * C(side * 9.3, 1.3, 5.4), look.hex, 2.4)
	end
	-- Sign board on top of the ring.
	part("SignEdge", V(21.4, 5.6, 1.8), base * C(0, 22.2, 0.4), ink, true)
	local sign = part("SignFace", V(20.4, 4.6, 0.3), base * C(0, 22.2, 1.35), look.hex)
	Build.label(sign, Back, tostring(mode) .. "인 플레이", "FFFFFF", 0.06)
	-- The hall side is signed as well.
	local rear = part("SignFace", V(20.4, 4.6, 0.3), base * C(0, 22.2, -0.55), look.hex)
	Build.label(rear, Enum.NormalId.Front, tostring(mode) .. "인 플레이", "FFFFFF", 0.06)
	part("SignTrim", V(22, 0.6, 2.2), base * C(0, 25.2, 0.4), gold, false, Material.Metal)
	for _, side in ipairs({ -1, 1 }) do
		ball("SignBall", base * C(side * 10.6, 25.9, 0.4), 1.6, look.light)
	end
	part("CountEdge", V(10.2, 2.7, 0.8), base * C(0, 3.1, 3.3), ink)
	local plate = part("Count", V(9.6, 2.1, 0.2), base * C(0, 3.1, 3.75), gold)
	counts[mode] = Build.label(plate, Back, "0 / " .. mode .. " 대기", ink, 0.06)
	-- Torn pages in the doorway show how one drawing is divided.
	local rows = if mode == 2 then 1 else 2
	local w, h = 4.3, if mode == 2 then 6.4 else 3.5
	for i = 0, mode - 1 do
		local px = (i % 2 - 0.5) * (w + 0.7)
		local py = if rows == 1 then 11.4 else 13.4 - math.floor(i / 2) * (h + 0.6)
		local sheet = part("Page", V(w, h, 0.25), base * C(px, py, 1.5), if i == 0 then gold else "FFFFFF")
		sheet.CastShadow = false
		Build.label(sheet, Back, if i == 0 then "나" else "?", ink, 0.2)
		animate(sheet, "sway", i * 1.4)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex(look.light)
	glow.Range = 30
	glow.Brightness = 1.4
	glow.Parent = pool
	local field = Build.hidden("Sparkles", V(13, 0.1, 5), base * C(0, 1.6, 2))
	Build.spray(field, {
		color = { "FFFFFF", look.hex },
		rate = 20,
		life = { 1.8, 3 },
		speed = { 3, 6 },
		size = { 0.8, 0 },
		glow = 0.5,
	})
	local anchor = Build.hidden("Join", V(1, 1, 1), base * C(0, 3.4, 4))
	Build.prompt(anchor, tostring(mode) .. "인 참가", 14, function(player)
		join(player, mode)
	end)
	doorway(base, function(player)
		join(player, mode)
	end)
	-- Clients hang a start sign here. See GuideController.
	Build.tag(Build.hidden("Start" .. mode, V(1, 1, 1), base * C(0, 6.6, 4)), "HalfDrawStart")
end

-- The practice robot offers both sizes of game: E for two players, R for four.
function Town.robot(base: CFrame, bots: (Player, number) -> ())
	local u = 1.3
	local function at(x: number, y: number, z: number): CFrame
		return base * C(x * u, y * u, z * u)
	end
	disc("BotPad", at(0, 0.1, 0), 9.6 * u, 0.9, ink, true)
	disc("BotPadTop", at(0, 0.4, 0), 8.6 * u, 0.7, lilac, true)
	for i, side in ipairs({ -1, 1 }) do
		local hex = if i == 1 then coral else mint
		part("BotFoot", V(1.6, 0.9, 2.3) * u, at(side * 1.15, 1.1, 0.2), ink, true)
		disc("BotLeg", at(side * 1.15, 1.9, 0), 0.8 * u, 1.2 * u, "C9CFDD", false, Material.Metal)
		ball("BotShoulder", at(side * 2.55, 4.5, 0), 1.4 * u, ink)
		disc("BotArm", at(side * 3, 3.6, 0.7) * CFrame.Angles(rad(-48), 0, 0), 0.75 * u, 2.2 * u, "C9CFDD")
		local eye = blob("BotEye", at(side * 1.1, 8.05, 2.05), V(0.9, 1.15, 0.2) * u, "7CF3D6")
		eye.Material = Material.Neon
		disc("BotEar", at(side * 2.9, 7.8, 0) * CFrame.Angles(0, 0, rad(90)), 1.7 * u, 0.7 * u, hex)
		part("BotHeadCap", V(2.3, 0.5, 3) * u, at(side * 1.15, 9.85, 0), hex)
		-- One tag for each size of game hangs under the sign.
		local mode = i * 2
		disc("BotTagCord", at(side * 2, 3.02, 2.5), 0.2 * u, 0.7 * u, ink)
		part("BotTagEdge", V(3.7, 1.7, 0.3) * u, at(side * 2, 2.05, 2.5), ink)
		local tag = part("BotTag", V(3.3, 1.3, 0.12) * u, at(side * 2, 2.05, 2.7), hex)
		Build.label(tag, Back, mode .. "인", "FFFFFF", 0.06)
		local prompt = Build.prompt(tag, "봇이랑 " .. mode .. "인 시작", 11, function(player)
			bots(player, mode)
		end)
		if i == 2 then
			prompt.KeyboardKeyCode = Enum.KeyCode.R
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		end
		prompt.UIOffset = Vector2.new(0, if i == 1 then 40 else -40)
	end
	part("BotBody", V(4.2, 3.2, 3) * u, at(0, 3.9, 0), "EEF1F8", true)
	disc("BotNeck", at(0, 5.7, 0), 1.6 * u, 0.6 * u, ink)
	part("BotHead", V(5.4, 3.7, 3.8) * u, at(0, 7.8, 0), "EEF1F8", true)
	part("BotVisor", V(4.6, 2.7, 0.2) * u, at(0, 7.8, 1.95), ink)
	part("BotSmile", V(1.3, 0.24, 0.12) * u, at(0, 7.05, 2.08), "7CF3D6", false, Material.Neon)
	disc("BotAntenna", at(0, 10.7, 0), 0.25 * u, 1.4 * u, ink)
	animate(ball("BotBulb", at(0, 11.7, 0), 1.1 * u, gold, Material.Neon), "bounce", 2)
	-- It holds its own sign.
	part("BotSignEdge", V(8.4, 2.5, 0.35) * u, at(0, 4.45, 2.5), ink)
	local sign = part("BotSign", V(7.9, 2, 0.15) * u, at(0, 4.45, 2.72), paper)
	Build.label(sign, Back, "봇이랑 하기", ink, 0.08)
end

local function window(spot: CFrame, frame: string)
	part("WindowFrame", V(5.4, 5.8, 0.5), spot, frame)
	local glass = part("WindowGlass", V(4.4, 4.8, 0.3), spot * C(0, 0, 0.2), "FFE3A3", false, Material.Neon)
	glass.Transparency = 0.15
	part("WindowBar", V(0.35, 4.8, 0.3), spot * C(0, 0, 0.35), frame)
	part("WindowBar", V(4.4, 0.35, 0.3), spot * C(0, 0.4, 0.35), frame)
	for _, side in ipairs({ -1, 1 }) do
		part("Shutter", V(1.9, 5.4, 0.35), spot * C(side * 3.7, 0, 0.15), "6FB7E8", false, Material.WoodPlanks)
	end
	part("FlowerBox", V(5.8, 1, 1.4), spot * C(0, -3.3, 0.9), "A9774B", false, Material.WoodPlanks)
	for i = -2, 2 do
		ball("BoxFlower", spot * C(i * 1.1, -2.6, 0.9 + (i % 2) * 0.2), 1, if i % 2 == 0 then pink else gold)
	end
end

type House = { wall: string, roof: string, roofDark: string, awning: string, caption: string }

-- Two floors: an open counter below, windows and a painted sign above.
function Town.house(base: CFrame, look: House, stock: (CFrame) -> (), open: (Player) -> ())
	part("HouseBase", V(32, 4, 24), base * C(0, -1.6, -1), "D9C6A2", true, Material.Limestone)
	part("HouseFloor", V(29, 0.2, 21), base * C(0, 0.42, -1), "B98455", true, Material.WoodPlanks)
	part("HouseBack", V(28, 11, 1), base * C(0, 5.9, -10), look.wall, true, Material.Plaster)
	for _, side in ipairs({ -1, 1 }) do
		part("HouseSide", V(1, 11, 17), base * C(side * 13.5, 5.9, -2), look.wall, true, Material.Plaster)
		part("HousePost", V(1.4, 11, 1.4), base * C(side * 13.5, 5.9, 7), "8D5B3A", true, Material.Wood)
	end
	-- Upper floor steps out over the counter.
	part("Upper", V(30, 9.6, 19), base * C(0, 16.8, -1.4), look.wall, true, Material.Plaster)
	part("BeamLow", V(31, 1, 20), base * C(0, 11.9, -1.4), "8D5B3A", false, Material.Wood)
	part("BeamHigh", V(31, 0.9, 20), base * C(0, 21.6, -1.4), "8D5B3A", false, Material.Wood)
	for _, x in ipairs({ -14.8, 14.8 }) do
		part("Timber", V(1, 9.6, 0.6), base * C(x, 16.8, 8.3), "8D5B3A", false, Material.Wood)
	end
	for _, side in ipairs({ -1, 1 }) do
		window(base * C(side * 9.2, 17.6, 8.2), "FFFFFF")
	end
	local eave = base * C(0, 22, -1.4)
	Build.gable("Gable", eave, 30, 11, 19, look.wall, Material.Plaster)
	Build.roof(eave, 34, 12.4, 22, 1, look.roof, look.roof, look.roofDark)
	-- Round sign on the gable. It reads from the arrival mat, above everything in front of the house.
	local badge = base * C(0, 26.2, 8.2)
	for i, rim in ipairs({ { 9.2, ink }, { 8.6, "FFFFFF" }, { 7.8, look.awning } }) do
		disc(
			"GableSign",
			badge * C(0, 0, i * 0.12) * CFrame.Angles(rad(90), 0, 0),
			rim[1] :: number,
			0.6,
			rim[2] :: string
		)
	end
	local plaque = part("GableText", V(7, 2.9, 0.1), badge * C(0, 0, 0.66), look.awning)
	Build.label(plaque, Back, look.caption, ink, 0.02)
	-- A crayon does duty as the chimney.
	Props.crayon(base * C(9.5, 32, -4), look.awning, 8)
	-- Counter and striped awning.
	part("Counter", V(25, 3.4, 2), base * C(0, 2.1, 7.6), "C48A58", true, Material.WoodPlanks)
	part("CounterTop", V(26.4, 0.5, 3), base * C(0, 4, 7.8), "FBEBCB", true)
	for i = 0, 9 do
		local x = -13.05 + i * 2.9
		local tint = if i % 2 == 0 then look.awning else "FFFFFF"
		part("Awning", V(2.9, 0.35, 6.4), base * C(x, 10.7, 10.4) * CFrame.Angles(rad(20), 0, 0), tint, true)
		disc("AwningTip", base * C(x, 9.3, 13.3) * CFrame.Angles(rad(90), 0, 0), 2.9, 0.35, tint)
	end
	part("HouseSignEdge", V(17, 4.8, 0.9), base * C(0, 14.6, 9.4), ink)
	local sign = part("HouseSign", V(16, 3.9, 0.3), base * C(0, 14.6, 9.95), paper)
	Build.label(sign, Back, look.caption, ink, 0.04)
	part("HouseSignTrim", V(17.6, 0.5, 1.2), base * C(0, 17.2, 9.4), look.awning)
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromHex("FFE0A8")
	lamp.Range = 24
	lamp.Brightness = 1.3
	lamp.Parent = Build.hidden("ShopLight", V(1, 1, 1), base * C(0, 9.4, 1))
	stock(base)
	local anchor = Build.hidden("HousePrompt", V(1, 1, 1), base * C(0, 4, 10.4))
	Build.prompt(anchor, look.caption .. " 열기", 14, open)
end

-- Goods for the two houses ---------------------------------------------------------------------------

function Town.pictures(base: CFrame)
	for i, tint in ipairs({ "FFB347", "7FC8F8", "B7E27A", "FFB3D1" }) do
		local spot = base * C(-9.6 + (i - 1) * 6.4, 7.2, -9.3)
		part("PictureEdge", V(5, 5, 0.3), spot, ink)
		part("Picture", V(4.2, 4.2, 0.14), spot * C(0, 0, 0.2), "FFFFFF")
		blob("PictureShape", spot * C(0, -0.1, 0.3), V(2.6, 2.3, 0.14), tint)
		for _, side in ipairs({ -1, 1 }) do
			blob("PictureEar", spot * C(side * 0.82, 1.02, 0.3), V(0.95, 1.1, 0.14), tint)
			blob("PictureEye", spot * C(side * 0.5, 0, 0.4), V(0.3, 0.42, 0.1), ink)
		end
	end
	for i, tint in ipairs({ coral, sky, mint }) do
		local spot = base * C(-7 + (i - 1) * 7, 4.36, 7.8) * CFrame.Angles(0, rad((i - 2) * -12), 0)
		part("OpenBook", V(4, 0.24, 2.4), spot, "FFFFFF")
		part("BookCover", V(4.3, 0.12, 2.7), spot * C(0, -0.14, 0), tint)
		part("BookSpine", V(0.18, 0.28, 2.4), spot * C(0, 0.02, 0), tint)
	end
	-- Giant frame leaning on the ridge.
	local frame = base * C(-7, 33.6, 3)
	part("RoofFrame", V(8, 8, 0.8), frame, gold, false, Material.Metal)
	part("RoofPicture", V(6.6, 6.6, 0.3), frame * C(0, 0, 0.4), "FFFFFF")
	part("RoofHalf", V(3.3, 6.6, 0.1), frame * C(-1.65, 0, 0.58), "FF9A52")
	part("RoofHalf", V(3.3, 6.6, 0.1), frame * C(1.65, 0, 0.58), "76B4FF")
end

function Town.paints(base: CFrame)
	for row = 0, 1 do
		local y = 5.2 + row * 2.9
		part("ShelfBoard", V(25, 0.35, 1.6), base * C(0, y, -8.8), "A9774B", false, Material.WoodPlanks)
		for i = 0, 8 do
			local tint = ({ coral, gold, mint, sky, lilac, pink })[(i + row * 2) % 6 + 1]
			disc("Pot", base * C(-10.4 + i * 2.6, y + 0.95, -8.8), 1.5, 1.6, tint)
			disc("PotLid", base * C(-10.4 + i * 2.6, y + 1.85, -8.8), 1.6, 0.3, ink)
		end
	end
	for i, tint in ipairs({ sky, coral, gold, mint }) do
		Props.bucket(base * C(-12.5 + i * 5, 4.25, 7.8), tint, 1.8)
	end
	-- Giant palette on the roof.
	local tilt = base * C(-7, 33.4, 3) * CFrame.Angles(rad(90), 0, 0)
	blob("Palette", tilt, V(11, 0.9, 8.4), "E8B985")
	disc("PaletteHole", tilt * C(3.1, 0.12, 1.9), 1.7, 0.9, ink)
	for i, tint in ipairs({ coral, gold, mint, sky, lilac }) do
		local a = rad(-150 + i * 42)
		blob("PaletteDab", tilt * C(math.cos(a) * 3.7, 0.5, math.sin(a) * 2.6), V(1.9, 0.6, 1.7), tint)
	end
end

-- Easels --------------------------------------------------------------------------------------------

function Town.canvas(name: string, size: Vector3, cf: CFrame, mode: string): Part
	local sheet = part(name, size, cf, "FFFFFF")
	sheet:SetAttribute("Show", mode)
	Build.tag(sheet, "HalfDrawCanvas")
	return sheet
end

-- Tall easels play example rounds so newcomers see the idea before joining.
function Town.easel(base: CFrame, hex: string)
	disc("EaselStep", base * C(0, 0, 0), 24, 1.2, "EADCC0", true, Material.Limestone)
	disc("EaselPad", base * C(0, 0.5, 0), 21.5, 1, hex, true)
	for _, side in ipairs({ -1, 1 }) do
		Build.bar(
			"EaselLeg",
			(base * C(side * 9, 0.8, 0.6)).Position,
			(base * C(side * 3.4, 33, -1.6)).Position,
			1.3,
			1.3,
			"9A6545",
			true,
			Material.Wood
		)
	end
	Build.bar(
		"EaselBack",
		(base * C(0, 0.8, -8)).Position,
		(base * C(0, 31, -1.6)).Position,
		1.3,
		1.3,
		"865539",
		true,
		Material.Wood
	)
	part("EaselShelf", V(22, 1, 3.4), base * C(0, 7, 1), "865539", true, Material.Wood)
	part("FrameEdge", V(21.4, 21.4, 1), base * C(0, 18.3, 0.4), ink, true)
	part("Frame", V(20.4, 20.4, 1), base * C(0, 18.3, 0.6), gold)
	Town.canvas("BigCanvas", V(18, 18, 0.3), base * C(0, 18.3, 1.1), "split")
	for i, tint in ipairs({ coral, gold, mint, sky }) do
		Props.crayon(base * C(-7.6 + i * 1.7, 8.2, 2.2) * CFrame.Angles(0, 0, rad(90)), tint, 1.4)
	end
	Props.bucket(base * C(-7.6, 1, 6.4), hex, 3)
	Props.bucket(base * C(7.6, 1, 6.4), gold, 3)
end

function Town.smallEasel(base: CFrame)
	for _, side in ipairs({ -1, 1 }) do
		local spot = base * C(side * 1.9, 4.8, -0.5) * CFrame.Angles(0, 0, rad(side * 9))
		part("Tripod", V(0.5, 10, 0.5), spot, "9A6545", true, Material.Wood)
	end
	part("Tripod", V(0.5, 9.8, 0.5), base * C(0, 4.6, -2) * CFrame.Angles(rad(16), 0, 0), "865539")
	part("Ledge", V(6.8, 0.45, 1.3), base * C(0, 2.9, 0.1), "865539")
	part("SmallFrame", V(6.9, 6.9, 0.4), base * C(0, 6.5, -0.1), ink)
	Town.canvas("SmallCanvas", V(6.2, 6.2, 0.2), base * C(0, 6.5, 0.2), "whole")
end

return Town
