--!strict
-- Hangs an illustrated crest behind a showpiece title. The plain pill stays until the crest is painted.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Crests = require(Shared.Crests)
local Encoding = game:GetService("EncodingService")
local Sparks = require(script.Parent.Sparks)
local UI = require(script.Parent.UI)
local Banners = {}
local hex = Color3.fromHex

-- Pictures by title. False means this device cannot make them.
local painted: { [string]: Content | false } = {}
local queue: { string } = {}
local waiting: { [string]: { () -> () } } = {}
local working = false
-- The same 1.5x RGBA source as Stencil, baked offline by tools/BakeCrests.mjs.
-- Read only bundled StringValues, never image data from a remote.
local resolution = Vector2.new(Crests.width * 1.5, Crests.height * 1.5)
local function unpackArt(id: string): buffer?
	local collection = script.Parent:WaitForChild("CrestArt", 5)
	local encoded = collection and collection:WaitForChild(id, 5)
	if not encoded or not encoded:IsA("StringValue") then
		return nil
	end
	local raw = buffer.fromstring((encoded.Value:gsub("%s", "")))
	local packed = Encoding:Base64Decode(raw)
	local algorithm = Enum.CompressionAlgorithm.Zstd
	if Encoding:GetDecompressedBufferSize(packed, algorithm) ~= resolution.X * resolution.Y * 4 then
		return nil
	end
	return Encoding:DecompressBuffer(packed, algorithm)
end

local function work()
	working = true
	task.spawn(Sparks.prepare)
	while #queue > 0 do
		local id = table.remove(queue, 1) :: string
		local ok, pixels = pcall(unpackArt, id)
		painted[id] = if ok and pixels then Sparks.fromPixels(resolution, pixels) or false else false
		local calls = waiting[id] or {}
		waiting[id] = nil
		if painted[id] then
			for _, call in ipairs(calls) do
				task.spawn(call)
			end
		end
	end
	working = false
end

function Banners.knows(id: string?): boolean
	return id ~= nil and Crests.all[id] ~= nil
end

-- Says whether the crest can be drawn now. If not, `later` runs once it can.
function Banners.ready(id: string, later: () -> ()): boolean
	if painted[id] ~= nil then
		return painted[id] ~= false
	end
	if waiting[id] then
		table.insert(waiting[id], later)
		return false
	end
	waiting[id] = { later }
	table.insert(queue, id)
	if not working then
		task.spawn(work)
	end
	return false
end

-- Draws the crest centred on (x, y) and returns its animation.
function Banners.draw(
	parent: Instance,
	id: string,
	label: string,
	x: number,
	y: number,
	size: number,
	calm: boolean?
): ((number) -> ())?
	local crest = Crests.all[id]
	local holder = UI.box(parent, x - Crests.width * size / 2, y - Crests.height * size / 2, 10, 10, nil)
	holder.Name = "Crest"
	holder.Size = UDim2.fromOffset(Crests.width * size, Crests.height * size)
	local function image(content: Content): ImageLabel
		local picture = Instance.new("ImageLabel")
		picture.BackgroundTransparency = 1
		picture.ImageContent = content
		picture.Size = UDim2.fromScale(1, 1)
		picture.Parent = holder
		return picture
	end
	image(painted[id] :: Content)
	local room, tall = crest.room * size, crest.size * size
	local caption = UI.text(
		holder,
		label,
		(Crests.width * size - room) / 2,
		(Crests.height / 2 + (crest.drop or 0)) * size - tall,
		room,
		tall * 2,
		tall,
		UI.white
	)
	caption.Rotation = crest.turn or 0
	caption.ZIndex = 3
	UI.sticker(caption, math.max(1, 2.8 * size), hex(crest.line))
	local keys = {}
	for i, tone in ipairs(crest.text) do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(1, #crest.text - 1), hex(tone)))
	end
	local ink = Instance.new("UIGradient")
	ink.Rotation = 90
	ink.Color = if #keys > 1 then ColorSequence.new(keys) else ColorSequence.new(hex(crest.text[1]))
	ink.Parent = caption
	if calm then
		return nil
	end
	-- Four glints wander over the crest, each to a new spot when it has faded.
	local stars: { ImageLabel } = {}
	return function(t: number)
		if #stars == 0 then
			local glint = Sparks.look("glint")
			if not glint then
				return
			end
			for i = 1, 4 do
				local star = image(glint)
				star.AnchorPoint = Vector2.new(0.5, 0.5)
				star.Size = UDim2.fromOffset(0, 0)
				star.ZIndex = 4
				stars[i] = star
			end
		end
		for i, star in ipairs(stars) do
			local beat = t * 0.55 + i * 0.25
			local turn, phase = math.floor(beat), beat % 1
			local glow = math.max(0, math.sin(phase * math.pi * 2))
			local a = (turn * 2.4 + i * 1.57) % (math.pi * 2)
			local wide = glow * 44 * size
			star.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.38, 0.5 + math.sin(a) * 0.3)
			star.Size = UDim2.fromOffset(wide, wide)
			star.Rotation = phase * 40
		end
	end
end

return Banners
