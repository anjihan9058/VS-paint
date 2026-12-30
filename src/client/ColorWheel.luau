--!strict
-- The disc and brightness strip use the same HSV coordinates as their pointers.
-- If EditableImage is unavailable use a rectangular hue/saturation gradient.
local AssetService = game:GetService("AssetService")
local Ink = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Ink)
local UI = require(script.Parent.UI)
local Wheel = {}
local resolution = 180
local pixels: buffer? = nil

local function packed(c: Color3): number
	return Ink.rgb(math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

local function paint(): buffer
	if pixels then
		return pixels
	end
	local size = resolution
	local data = buffer.create(size * size * 4)
	local radius = (size - 1) / 2
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local dx, dy = x - radius, y - radius
			local dist = math.sqrt(dx * dx + dy * dy)
			local edge = math.clamp(radius - dist + 0.5, 0, 1)
			if edge > 0 then
				local h = (math.atan2(dy, dx) / (math.pi * 2)) % 1
				local rgb = packed(Color3.fromHSV(h, math.min(1, dist / radius), 1))
				buffer.writeu32(data, (y * size + x) * 4, rgb + math.round(edge * 255) * 0x1000000)
			end
		end
	end
	pixels = data
	return data
end

local function drawDisc(area: Frame, noImage: boolean): boolean
	if not noImage then
		local canvas: EditableImage? = nil
		local ok = pcall(function()
			local side = Vector2.new(resolution, resolution)
			local image = assert(AssetService:CreateEditableImage({ Size = side }))
			canvas = image
			image:WritePixelsBuffer(Vector2.zero, side, paint())
			local label = Instance.new("ImageLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.ImageContent = Content.fromObject(image)
			label.Name = "ColourDisc"
			label.Parent = area
			label.Destroying:Connect(function()
				image:Destroy()
			end)
		end)
		if ok then
			return true
		end
		if canvas then
			canvas:Destroy()
		end
	end
	area.BackgroundTransparency = 0
	local grad = Instance.new("UIGradient")
	local keys = {}
	for i = 0, 6 do
		table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
	end
	grad.Color = ColorSequence.new(keys)
	grad.Parent = area
	local fade = UI.box(area, 0, 0, area.Size.X.Offset, area.Size.Y.Offset, UI.white, 7)
	local alpha = Instance.new("UIGradient")
	alpha.Rotation = 90
	alpha.Transparency = NumberSequence.new(1, 0)
	alpha.Parent = fade
	return false
end

function Wheel.mount(root: Frame, doc: any, noImage: boolean, bind: any)
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	local size = math.min(h - 10, w - 42)
	local x, y = math.floor((w - size - 32) / 2), math.floor((h - size) / 2)
	local field = UI.box(root, x, y, size, size, nil, 7)
	field.Name = "HueSaturation"
	local disc = drawDisc(field, noImage)
	local pick = UI.box(field, 0, 0, 11, 11, UI.white, 6)
	pick.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.outline(pick, 1.5, UI.ink)
	UI.outline(UI.box(pick, 2, 2, 7, 7, nil, 4), 1.5, UI.white)
	local strip = UI.box(root, x + size + 15, y, 16, size, UI.white, 6)
	strip.Name = "Brightness"
	UI.outline(strip, 1, UI.ink)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Parent = strip
	local mark = UI.box(strip, -3, 0, 22, 6, UI.white, 3)
	mark.AnchorPoint = Vector2.new(0, 0.5)
	UI.outline(mark, 1.5, UI.ink)
	local target = UI.box(root, x + size + 7, y, 32, size, nil)
	target.Name = "ValueInput"
	local hue, sat, value = 0, 0, 1
	local color = -1
	local function show()
		local angle = hue * 2 * math.pi
		pick.Position = if disc
			then UDim2.fromScale((1 + math.cos(angle) * sat) / 2, (1 + math.sin(angle) * sat) / 2)
			else UDim2.fromScale(hue, 1 - sat)
		pick.BackgroundColor3 = Color3.fromHSV(hue, sat, value)
		fade.Color = ColorSequence.new(Color3.fromHSV(hue, sat, 1), Color3.new())
		mark.Position = UDim2.new(0, -3, 1 - value, 0)
	end
	local function apply()
		color = packed(Color3.fromHSV(hue, sat, value))
		doc.setColor(color)
		show()
	end
	bind(field, function(p: Vector3)
		if doc.lock then
			return
		end
		local u = (p.X - field.AbsolutePosition.X) / field.AbsoluteSize.X
		local v = (p.Y - field.AbsolutePosition.Y) / field.AbsoluteSize.Y
		if disc then
			hue = (math.atan2(v - 0.5, u - 0.5) / (math.pi * 2)) % 1
			sat = math.min(1, math.sqrt((u - 0.5) ^ 2 + (v - 0.5) ^ 2) * 2)
		else
			hue, sat = math.clamp(u, 0, 1), 1 - math.clamp(v, 0, 1)
		end
		if value == 0 or color == Ink.palette[2] then
			value = 1
		end
		apply()
	end)
	bind(target, function(p: Vector3)
		if doc.lock then
			return
		end
		value = 1 - math.clamp((p.Y - strip.AbsolutePosition.Y) / strip.AbsoluteSize.Y, 0, 1)
		apply()
	end)
	return function()
		if color ~= doc.color then
			color = doc.color
			hue, sat, value = Color3.fromRGB(Ink.channels(color)):ToHSV()
			show()
		end
	end
end
return Wheel
