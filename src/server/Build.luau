--!strict
-- Primitive builders for the plaza. Everything is a plain Part, so there are no uploads to approve.
local CollectionService = game:GetService("CollectionService")
local Build = {}
local V = Vector3.new
local C = CFrame.new
local Smooth = Enum.Material.SmoothPlastic

Build.root = Instance.new("Model")
Build.root.Name = "HalfDrawPlaza"
Build.font = Font.new("rbxassetid://12187361718", Enum.FontWeight.ExtraBold)
Build.back = Enum.NormalId.Back

-- While set, everything built grows around `pivot`. Used to enlarge a finished piece as a whole.
local zoom: { pivot: CFrame, by: number }? = nil
local function grown(cf: CFrame): CFrame
	if not zoom then
		return cf
	end
	local from = zoom.pivot:Inverse() * cf
	return zoom.pivot * C(from.Position * zoom.by) * (from - from.Position)
end

function Build.enlarge(pivot: CFrame, by: number, make: () -> ())
	zoom = { pivot = pivot, by = by }
	make()
	zoom = nil
end

local function setup(p: any, name: string, size: Vector3, cf: CFrame, hex: string, solid: boolean?, material: any)
	p.Name = name
	p.Size = if zoom then size * zoom.by else size
	p.CFrame = grown(cf)
	p.Color = Color3.fromHex(hex)
	p.Material = material or Smooth
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = solid == true
	-- Tiny trim never casts a shadow. That keeps the shadow pass cheap on phones.
	p.CastShadow = size.X * size.Y * size.Z > 3
	p.Parent = Build.root
	return p
end

function Build.part(
	name: string,
	size: Vector3,
	cf: CFrame,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): Part
	return setup(Instance.new("Part"), name, size, cf, hex, solid, material)
end

-- The slope rises from the front edge (-Z) to the full height at the back (+Z).
function Build.wedge(
	name: string,
	size: Vector3,
	cf: CFrame,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): WedgePart
	return setup(Instance.new("WedgePart"), name, size, cf, hex, solid, material)
end

-- Upright cylinder whose centre sits on cf.
function Build.disc(
	name: string,
	cf: CFrame,
	diameter: number,
	height: number,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): Part
	local size = V(height, diameter, diameter)
	local p = Build.part(name, size, cf * CFrame.Angles(0, 0, math.pi / 2), hex, solid, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- True sphere. Unlike a blob it keeps the texture of its material.
function Build.ball(name: string, cf: CFrame, diameter: number, hex: string, material: Enum.Material?): Part
	local p = Build.part(name, V(diameter, diameter, diameter), cf, hex, false, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Soft ellipsoid for clouds, hills and faces.
function Build.blob(name: string, cf: CFrame, size: Vector3, hex: string): Part
	local p = Build.part(name, size, cf, hex)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Frame halfway along a line, looking at its end. Safe for vertical lines too.
local function between(from: Vector3, to: Vector3): CFrame
	local look = (to - from).Unit
	local side = if math.abs(look.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local right = look:Cross(side).Unit
	return CFrame.fromMatrix((from + to) / 2, right, right:Cross(look), -look)
end

-- Square bar and round rod spanning two points.
function Build.bar(
	name: string,
	from: Vector3,
	to: Vector3,
	width: number,
	height: number,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): Part
	return Build.part(name, V(width, height, (to - from).Magnitude), between(from, to), hex, solid, material)
end

function Build.rod(
	name: string,
	from: Vector3,
	to: Vector3,
	diameter: number,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): Part
	local cf = between(from, to) * CFrame.Angles(0, math.pi / 2, 0)
	local p = Build.part(name, V((to - from).Magnitude, diameter, diameter), cf, hex, solid, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Any flat triangle, made from two wedges that meet along its height.
function Build.triangle(
	name: string,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	hex: string,
	thickness: number,
	material: Enum.Material?
)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		a, c = c, a
	elseif ac:Dot(ac) > bc:Dot(bc) and ac:Dot(ac) > ab:Dot(ab) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local first, second = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if first > 0.02 then
		local cf = CFrame.fromMatrix((a + b) / 2, right, up, back)
		Build.wedge(name, V(thickness, height, first), cf, hex, false, material)
	end
	if second > 0.02 then
		local cf = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		Build.wedge(name, V(thickness, height, second), cf, hex, false, material)
	end
end

-- Eight-sided cone for parasols and tower roofs. Colours alternate around it.
function Build.tent(name: string, tip: CFrame, radius: number, drop: number, hexes: { string }, sides: number?)
	local n = sides or 8
	local rim = {}
	for i = 0, n do
		local a = i * math.pi * 2 / n
		rim[i] = (tip * C(math.sin(a) * radius, -drop, math.cos(a) * radius)).Position
	end
	for i = 1, n do
		Build.triangle(name, tip.Position, rim[i - 1], rim[i], hexes[(i - 1) % #hexes + 1], 0.22)
	end
end

-- Band of straight blocks around a circle. `width` runs outwards and `height` runs up from cf.
function Build.ring(
	name: string,
	cf: CFrame,
	radius: number,
	width: number,
	height: number,
	count: number,
	hexes: { string },
	solid: boolean?,
	material: Enum.Material?,
	keep: ((number) -> boolean)?
)
	local span = 2 * (radius + width / 2) * math.tan(math.pi / count) + 0.02
	for i = 0, count - 1 do
		local a = i * math.pi * 2 / count
		if not keep or keep(math.deg(a)) then
			local spot = cf * CFrame.Angles(0, a, 0) * C(0, height / 2, radius)
			Build.part(name, V(span, height, width), spot, hexes[i % #hexes + 1], solid, material)
		end
	end
end

-- Exact slice of a flat ring: one block and two wedges.
function Build.slice(name: string, cf: CFrame, inner: number, outer: number, angle: number, height: number, hex: string)
	local depth = outer - inner
	local near, far = 2 * inner * math.tan(angle / 2), 2 * outer * math.tan(angle / 2)
	local middle = cf * C(0, 0, inner + depth / 2)
	if near > 0.05 then
		Build.part(name, V(near, height, depth), middle, hex, true)
	end
	local side = (far - near) / 2
	for _, s in ipairs({ -1, 1 }) do
		local spot = middle * C(s * (near + side) / 2, 0, 0) * CFrame.Angles(0, 0, s * math.pi / 2)
		Build.wedge(name, V(height, side, depth), spot * CFrame.Angles(0, 0, math.pi), hex, true)
	end
end

-- Blocks along part of a circle that stands upright on cf. Zero degrees points up.
function Build.arc(
	name: string,
	cf: CFrame,
	radius: number,
	thick: number,
	depth: number,
	from: number,
	to: number,
	count: number,
	hexes: { string },
	material: Enum.Material?
): { Part }
	local step = math.rad(to - from) / count
	local span = 2 * (radius + thick / 2) * math.tan(step / 2) + 0.02
	local parts = {}
	for i = 0, count - 1 do
		local spot = cf * CFrame.Angles(0, 0, -math.rad(from) - (i + 0.5) * step) * C(0, radius, 0)
		parts[i + 1] = Build.part(name, V(span, thick, depth), spot, hexes[i % #hexes + 1], false, material)
	end
	return parts
end

-- Triangular prism. The ridge runs along Z.
function Build.gable(
	name: string,
	cf: CFrame,
	width: number,
	height: number,
	depth: number,
	hex: string,
	material: Enum.Material?
)
	for _, s in ipairs({ -1, 1 }) do
		local spot = cf * C(s * width / 4, height / 2, 0) * CFrame.Angles(0, -s * math.pi / 2, 0)
		Build.wedge(name, V(depth, height, width / 2), spot, hex, true, material)
	end
end

-- Two sloping slabs over a gable, each with its own colour, plus a ridge beam.
function Build.roof(
	cf: CFrame,
	width: number,
	height: number,
	depth: number,
	thick: number,
	left: string,
	right: string,
	trim: string
)
	local slope = math.atan2(height, width / 2)
	local length = math.sqrt(height * height + width * width / 4)
	for _, s in ipairs({ -1, 1 }) do
		local spot = cf * C(s * width / 4, height / 2, 0) * CFrame.Angles(0, 0, -s * slope) * C(0, thick / 2, 0)
		local tint = if s < 0 then left else right
		Build.part("Roof", V(length, thick, depth), spot, tint, true, Enum.Material.ClayRoofTiles)
		for _, z in ipairs({ -1, 1 }) do
			local edge = spot * C(0, 0.05, z * (depth / 2 + 0.2))
			Build.part("RoofTrim", V(length + 0.3, thick + 0.35, 0.6), edge, trim)
		end
	end
	Build.part("Ridge", V(1.4, 1, depth + 1), cf * C(0, height + thick * 0.8, 0), trim)
end

-- A cone made from shrinking discs. Used for pencil tips.
function Build.cone(
	name: string,
	cf: CFrame,
	diameter: number,
	height: number,
	steps: number,
	hex: string,
	top: number?
)
	local tip = top or 0
	for i = 0, steps - 1 do
		local t = (i + 0.5) / steps
		local d = diameter + (tip - diameter) * t
		Build.disc(name, cf * C(0, height * t, 0), math.max(0.1, d), height / steps, hex)
	end
end

function Build.pencil(cf: CFrame, hex: string, diameter: number, length: number)
	Build.disc("PencilBody", cf * C(0, length / 2, 0), diameter, length, hex, true)
	Build.disc("PencilBand", cf * C(0, length * 0.16, 0), diameter * 1.05, length * 0.05, "FFF4DA")
	local steps = math.clamp(math.ceil(diameter * 2.4), 5, 12)
	Build.cone("PencilWood", cf * C(0, length, 0), diameter * 0.98, diameter * 0.95, steps, "F0CC98", diameter * 0.3)
	Build.cone(
		"PencilLead",
		cf * C(0, length + diameter * 0.95, 0),
		diameter * 0.32,
		diameter * 0.35,
		math.max(1, steps // 3),
		hex
	)
end

-- Bitmap rows to blocks, merging equal neighbours in a row. Returns the parts so callers can animate them.
function Build.pixels(
	name: string,
	cf: CFrame,
	rows: { string },
	unit: number,
	colors: { [string]: string },
	depth: (number, string) -> number
): { Part }
	local parts = {}
	for row, line in ipairs(rows) do
		local col = 1
		while col <= #line do
			local first = col
			local symbol = string.sub(line, first, first)
			repeat
				col += 1
			until col > #line or string.sub(line, col, col) ~= symbol
			local tint = colors[symbol]
			if tint then
				local x = (first - 1 + (col - first) / 2 - #line / 2) * unit
				local spot = cf * C(x, (#rows - row + 0.5) * unit, 0)
				local size = V((col - first) * unit, unit, depth(row, symbol))
				table.insert(parts, Build.part(name, size, spot, tint))
			end
		end
	end
	return parts
end

-- Scaled text stops growing at 100px, so tall signs need fewer pixels per stud to fill their board.
function Build.label(p: BasePart, face: Enum.NormalId, value: string, hex: string, inset: number?): TextLabel
	local edge = inset or 0.1
	local tall = p.Size.Y * (1 - edge * 2)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = math.clamp(math.floor(88 / tall), 6, 50)
	surface.LightInfluence = 0
	surface.Parent = p
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(edge / 2, edge)
	text.Size = UDim2.fromScale(1 - edge, 1 - edge * 2)
	text.BackgroundTransparency = 1
	text.FontFace = Build.font
	text.TextColor3 = Color3.fromHex(hex)
	text.Text = value
	text:AddTag("HalfDrawLocalized")
	text.TextScaled = true
	text.Parent = surface
	return text
end

-- The client moves tagged parts around their home position. The server never updates them.
function Build.animate(p: BasePart, motion: string, phase: number, pivot: CFrame?)
	p.CanCollide = false
	p:SetAttribute("Home", p.CFrame)
	p:SetAttribute("Motion", motion)
	p:SetAttribute("Phase", phase)
	if pivot then
		p:SetAttribute("Pivot", grown(pivot))
	end
	CollectionService:AddTag(p, "HalfDrawMotion")
end

function Build.tag(p: BasePart, name: string)
	CollectionService:AddTag(p, name)
end

function Build.hidden(name: string, size: Vector3, cf: CFrame, solid: boolean?): Part
	local p = Build.part(name, size, cf, "FFFFFF", solid)
	p.Transparency = 1
	p.CastShadow = false
	return p
end

function Build.prompt(p: BasePart, action: string, reach: number, fire: (Player) -> ()): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "HALF DRAW"
	prompt.ActionText = action
	prompt:AddTag("HalfDrawLocalized")
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.1
	prompt.Parent = p
	prompt.Triggered:Connect(function(player)
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and (body.Position - p.Position).Magnitude <= reach + 6 then
			fire(player)
		end
	end)
	return prompt
end

type Spray = {
	color: { string },
	rate: number,
	life: { number },
	speed: { number },
	size: { number },
	pull: number?,
	spread: number?,
	glow: number?,
	face: Enum.NormalId?,
}

-- Soft round particles from a texture that ships with the client.
function Build.spray(holder: Instance, look: Spray): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local keys = {}
	for i, hex in ipairs(look.color) do
		local at = if #look.color == 1 then 0 else (i - 1) / (#look.color - 1)
		table.insert(keys, ColorSequenceKeypoint.new(at, Color3.fromHex(hex)))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, keys[1].Value))
	end
	e.Color = ColorSequence.new(keys)
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = look.rate
	e.Lifetime = NumberRange.new(look.life[1], look.life[2])
	e.Speed = NumberRange.new(look.speed[1], look.speed[2])
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, look.size[1]),
		NumberSequenceKeypoint.new(1, look.size[2]),
	})
	e.Acceleration = V(0, look.pull or 0, 0)
	e.SpreadAngle = Vector2.new(look.spread or 12, look.spread or 12)
	e.LightEmission = look.glow or 0.3
	e.EmissionDirection = look.face or Enum.NormalId.Top
	e.Parent = holder
	return e
end

function Build.at(x: number, z: number, yaw: number?): CFrame
	return C(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

return Build
