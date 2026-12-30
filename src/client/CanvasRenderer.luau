--!strict
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local palette = require(Shared.Palette)
local Ink = require(Shared.Ink)

local Renderer = {}
local colors: { Color3 } = {}
local rgba: { number } = {}
for index, hex in ipairs(palette) do
	local c = Color3.fromHex(hex)
	colors[index] = c
	rgba[index] = 4278190080 + math.round(c.R * 255) + math.round(c.G * 255) * 256 + math.round(c.B * 255) * 65536
end

-- Sparse frames are merged horizontally and vertically. A dense pattern can never allocate 16k objects.
type Run = { x: number, y: number, w: number, h: number, color: number }
local function rectangles(data: buffer, w: number, h: number, step: number): { Run }?
	local result: { Run } = {}
	local full = buffer.len(data) == w * h * 4
	local function read(index: number): number
		if full then
			return buffer.readu32(data, index * 4)
		end
		return rgba[buffer.readu8(data, index)] or rgba[1]
	end
	local previous: { [number]: Run } = {}
	for y = 0, h - 1, step do
		local row: { [number]: Run } = {}
		local x = 0
		while x < w do
			local first = x
			local c = read(y * w + x)
			repeat
				x += step
			until x == w or read(y * w + x) ~= c
			if c ~= 0xFFFFFFFF then
				local old = previous[first]
				if old and old.w == x - first and old.color == c then
					old.h += step
					row[first] = old
				else
					local run = { x = first, y = y, w = x - first, h = step, color = c }
					row[first] = run
					table.insert(result, run)
					if #result > 1024 then
						return nil
					end
				end
			end
		end
		previous = row
	end
	return result
end

function Renderer.new(parent: GuiObject, w: number, h: number, forceFallback: boolean?)
	local image: EditableImage? = nil
	local label = Instance.new("ImageLabel")
	label.Name = "Pixels"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = colors[1]
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Image = ""
	label.Parent = parent
	local pool: { Frame } = {}
	local converted: buffer? = nil
	local function release()
		if image then
			image:Destroy()
			image = nil
		end
	end
	if not forceFallback then
		local ok = pcall(function()
			local canvas = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
			if not canvas then
				return
			end
			image = canvas
			label.ImageContent = Content.fromObject(canvas)
		end)
		if not ok then
			release()
		end
	end
	label.Destroying:Connect(release)
	local function write(data: buffer)
		local full = buffer.len(data) == w * h * 4
		assert(full or buffer.len(data) == w * h)
		local canvas = image
		if canvas then
			local bytes = data
			if not full then
				bytes = converted or buffer.create(w * h * 4)
				converted = bytes
				for i = 0, w * h - 1 do
					buffer.writeu32(bytes, i * 4, rgba[buffer.readu8(data, i)] or rgba[1])
				end
			end
			local ok = pcall(function()
				canvas:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), bytes)
			end)
			if ok then
				return 1
			end
			release()
			label.Image = ""
		end
		local step = 1
		local runs = rectangles(data, w, h, step)
		while not runs do
			step *= 2
			runs = rectangles(data, w, h, step)
		end
		for i, r in ipairs(runs) do
			local bar = pool[i]
			if not bar then
				bar = Instance.new("Frame")
				bar.BorderSizePixel = 0
				bar.Parent = label
				pool[i] = bar
			end
			bar.Position = UDim2.fromScale(r.x / w, r.y / h)
			bar.Size = UDim2.fromScale(r.w / w, r.h / h)
			bar.BackgroundColor3 = Color3.fromRGB(Ink.channels(r.color))
			bar.Visible = true
		end
		for i = #runs + 1, #pool do
			pool[i].Visible = false
		end
		return step
	end
	return {
		label = label,
		write = write,
		native = function()
			return image ~= nil
		end,
	}
end

return Renderer
