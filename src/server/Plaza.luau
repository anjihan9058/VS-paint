--!strict
-- All geometry is built from Roblox primitives. No downloaded meshes, decals or packages.
local Lighting = game:GetService("Lighting")
local Plaza = {}
local V = Vector3.new
local C = CFrame.new
local deg = math.rad
local ink, paper, gold, coral, mint = "302D48", "FFF6DB", "FFD052", "FE7955", "50D2BF"
local root = Instance.new("Model")
root.Name = "HalfDrawPlaza"
local counts: { [number]: TextLabel } = {}

local function part(name: string, size: Vector3, cf: CFrame, hex: string, solid: boolean?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(hex)
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = solid == true
	p.CanQuery = true
	p.Parent = root
	return p
end

local function disc(name: string, x: number, y: number, z: number, d: number, h: number, color: string, solid: boolean?)
	return part(name, V(h, d, d), C(x, y, z) * CFrame.Angles(0, 0, deg(90)), color, solid, Enum.PartType.Cylinder)
end

local function title(p: Part, value: string, tint: string): TextLabel
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 52
	surface.LightInfluence = 0
	surface.Parent = p
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(0.035, 0.08)
	text.Size = UDim2.fromScale(0.93, 0.84)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBlack
	text.TextColor3 = Color3.fromHex(tint)
	text.Text = value
	text.TextScaled = true
	text.Parent = surface
	return text
end

local function pencil(cf: CFrame, color: string, h: number)
	part("Lacquer", V(1.2, h, 1.2), cf * C(0, h / 2, 0), color)
	part("Shine", V(0.18, h - 0.5, 0.04), cf * C(-0.3, h / 2, 0.61), paper)
	part("Ferrule", V(1.28, 0.58, 1.28), cf * C(0, h, 0), ink)
	part("Rubber", V(1.2, 0.85, 1.2), cf * C(0, h + 0.62, 0), "FFB0A6")
end

local function gate(mode: number, x: number, color: string, join: (Player, number) -> ())
	local z = -8
	disc("InkOutline", x, 0.17, z, 11.9, 0.28, ink, true)
	disc("Pad", x, 0.36, z, 11.45, 0.24, color, true)
	disc("PaperInset", x, 0.51, z, 9.8, 0.12, paper, true)
	for _, side in ipairs({ -1, 1 }) do
		pencil(C(x + side * 4.4, 0.42, z) * CFrame.Angles(0, 0, deg(-side * 3)), color, 9)
	end
	local backing = part("Sign", V(10.9, 3.6, 0.8), C(x, 7.65, z), ink)
	local sign = part("Caption", V(10.45, 3.15, 0.2), C(x, 7.65, z + 0.45), color)
	title(sign, tostring(mode) .. "인  플레이", ink)
	local label = part("Count", V(4.65, 1.3, 0.32), C(x, 5.65, z + 0.5), ink)
	counts[mode] = title(label, "0 / " .. mode, paper)
	local handle = part("Join", V(1, 1, 1), C(x, 2.6, z + 1.4), paper)
	handle.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "HALF DRAW"
	prompt.ActionText = tostring(mode) .. "인 참가"
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.12
	prompt.Parent = handle
	prompt.Triggered:Connect(function(player)
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and (body.Position - handle.Position).Magnitude <= 10 then
			join(player, mode)
		end
	end)
	backing.CastShadow = false
	for i = 0, mode - 1 do
		local h = if mode == 2 then 4.4 else 2.1
		local dy = if mode == 2 then 0 else (math.floor(i / 2) - 0.5) * 2.3
		part("Tile", V(2.1, 0.06, h), C(x + (i % 2 - 0.5) * 2.3, 0.59, z + dy), if i == 0 then color else "E6D8BE")
	end
end

local function tree(x: number, z: number, h: number, tint: string)
	local t = C(x, 0, z)
	part("Trunk", V(1.15, h, 1.15), t * C(0, h / 2, 0), "995F42")
	for i = -1, 1 do
		local crown = t * C(i * h * 0.32, h + (1 - math.abs(i)) * 2.2, i * 0.8)
		part(
			"Crown",
			V(h * 0.8, h * 0.83, h * 0.75),
			crown * CFrame.Angles(0, i, 0.18 * i),
			if i == 1 then "8AC87A" else tint
		)
	end
end

local function easel(x: number, z: number, text: string, tint: string, open: (Player) -> ())
	for _, side in ipairs({ -1, 1 }) do
		part("Tripod", V(0.53, 7.2, 0.6), C(x + side * 1.25, 3.45, z) * CFrame.Angles(0, 0, deg(side * 17)), "AF6845")
	end
	part("Paper", V(6.5, 3.5, 0.45), C(x, 4.15, z + 0.4), paper)
	part("Tape", V(1.85, 0.65, 0.1), C(x, 5.92, z + 0.7) * CFrame.Angles(0, 0, deg(-7)), tint)
	local tag = part("Sign", V(5.6, 1.55, 0.12), C(x, 4.05, z + 0.68), paper)
	title(tag, text, ink)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = tag
	prompt.Triggered:Connect(open)
end

-- A two-tone sculpted cat marks the meeting point. The drawing is built as extruded runs.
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
		a = "FF954F",
		b = "79B6FF",
		r = "F35B54",
		w = paper,
		c = "FC7685",
		y = gold,
	}
	disc("Plinth", 0, 0.32, -6.8, 4.15, 0.44, ink, true)
	disc("Plinth", 0, 0.58, -6.8, 3.95, 0.2, gold, true)
	local u = 0.226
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
				local y = 0.68 + (#pixels - row + 0.5) * u
				local depth = if row >= 5 and row <= 11 then 1.4 else 1.08
				part("Mascot", V((col - first) * u, u, depth), C(x, y, -6.8), tint)
			end
		end
	end
end

function Plaza.setCounts(two: number, four: number)
	counts[2].Text = tostring(two) .. " / 2"
	counts[4].Text = tostring(four) .. " / 4"
end

function Plaza.build(join: (Player, number) -> (), menu: (Player, string) -> ())
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.45
	Lighting.Ambient = Color3.fromHex("B9A9C6")
	Lighting.OutdoorAmbient = Color3.fromHex("CEE2F8")
	Lighting.GlobalShadows = true
	disc("Island", 0, -3.2, 0, 86, 6, "C7925F", true)
	disc("Green", 0, -0.35, 0, 87, 0.64, "8BD698", true)
	disc("Plaza", 0, 0, 1, 55, 0.18, "EED9B8", true)
	disc("Ring", 0, 0.1, 2, 40, 0.06, "FFF0CB", true)
	for i = 0, 23 do
		local a = i * math.pi / 12
		local cf = C(0, 0.16, 2) * CFrame.Angles(0, a, 0) * C(0, 0, 21.4)
		part("Chalk", V(3.4, 0.04, 0.3), cf, paper)
		if i % 2 == 0 then
			tree(35 * math.sin(a), 35 * math.cos(a), 6 + i % 5, if i % 3 == 0 then "54BD93" else "6AC5A8")
		end
	end
	for i = -4, 4 do
		local y = 11.4 + (i * i) * 0.17
		part(
			"Bunting",
			V(1.4, 1.4, 0.16),
			C(i * 3.2, y, -19) * CFrame.Angles(0, 0, deg(45)),
			({ coral, gold, mint })[i % 3 + 1]
		)
		part("String", V(3.4, 0.09, 0.08), C(i * 3.2, y + 0.8, -19) * CFrame.Angles(0, 0, i * 0.103), ink)
	end
	for _, side in ipairs({ -1, 1 }) do
		pencil(C(side * 14.6, 0.1, -19), gold, 15)
		for i = 1, 3 do
			local x = side * (12 + i * 2.5)
			disc("Tin", x, 1.1, -15.8, 2.6, 2, paper)
			disc("Paint", x, 2.18, -15.8, 2.64, 0.24, ({ coral, mint, gold })[i])
		end
	end
	local spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Name = "Sketchbook"
	spawnPoint.Anchored = true
	spawnPoint.Transparency = 1
	spawnPoint.CanCollide = false
	spawnPoint.Size = V(6, 1, 5)
	spawnPoint.CFrame = C(0, 0.75, 12)
	spawnPoint.Neutral = true
	spawnPoint.Duration = 0
	spawnPoint.Parent = root
	mascot()
	gate(2, -8, coral, join)
	gate(4, 8, mint, join)
	easel(-21, -1, "내 작품", coral, function(p)
		menu(p, "works")
	end)
	easel(21, -1, "상점", mint, function(p)
		menu(p, "shop")
	end)
	root.Parent = workspace
end

return Plaza
