--!strict
-- Primitive builders for the plaza. Everything is a plain Part, so there are no uploads to approve.
local CollectionService = game:GetService("CollectionService")
local Build = {}
local V = Vector3.new
local C = CFrame.new

Build.root = Instance.new("Model")
Build.root.Name = "HalfDrawPlaza"
Build.font = Font.new("rbxassetid://12187361718", Enum.FontWeight.ExtraBold)

function Build.part(
	name: string,
	size: Vector3,
	cf: CFrame,
	hex: string,
	solid: boolean?,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(hex)
	p.Material = material or Enum.Material.SmoothPlastic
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

-- Soft ellipsoid for foliage, clouds and hills.
function Build.blob(name: string, cf: CFrame, size: Vector3, hex: string): Part
	local p = Build.part(name, size, cf, hex)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- A cone made from shrinking discs. Used for pencil tips and roofs.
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
	Build.cone("PencilWood", cf * C(0, length, 0), diameter * 0.98, diameter * 0.95, 3, "F0CC98", diameter * 0.3)
	Build.cone("PencilLead", cf * C(0, length + diameter * 0.95, 0), diameter * 0.32, diameter * 0.35, 1, hex)
end

function Build.label(p: BasePart, face: Enum.NormalId, value: string, hex: string, inset: number?): TextLabel
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.LightInfluence = 0
	surface.Parent = p
	local edge = inset or 0.1
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(edge / 2, edge)
	text.Size = UDim2.fromScale(1 - edge, 1 - edge * 2)
	text.BackgroundTransparency = 1
	text.FontFace = Build.font
	text.TextColor3 = Color3.fromHex(hex)
	text.Text = value
	text.TextScaled = true
	text.Parent = surface
	return text
end

-- The client moves tagged parts around their home position. The server never updates them.
function Build.animate(p: BasePart, motion: string, phase: number)
	p.CanCollide = false
	p:SetAttribute("Home", p.CFrame)
	p:SetAttribute("Motion", motion)
	p:SetAttribute("Phase", phase)
	CollectionService:AddTag(p, "HalfDrawMotion")
end

function Build.tag(p: BasePart, name: string)
	CollectionService:AddTag(p, name)
end

function Build.prompt(p: BasePart, action: string, reach: number, fire: (Player) -> ())
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "HALF DRAW"
	prompt.ActionText = action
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
end

function Build.at(x: number, z: number, yaw: number?): CFrame
	return C(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

return Build
