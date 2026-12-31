--!strict
-- Hangs an illustrated crest behind a showpiece title. The plain pill stays until the crest is painted.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Crests = require(Shared.Crests)
local Stencil = require(Shared.Stencil)
local Sparks = require(script.Parent.Sparks)
local UI = require(script.Parent.UI)
local Banners = {}
local hex = Color3.fromHex

-- Pictures by title. False means this device cannot make them.
local painted: { [string]: Content | false } = {}
local queue: { string } = {}
local waiting: { [string]: { () -> () } } = {}
local working = false
-- Sharp enough for phones and light enough to paint while playing.
local detail = 1.5

local function work()
	working = true
	Sparks.prepare()
	while #queue > 0 do
		local id = table.remove(queue, 1) :: string
		local sheet = Stencil.new(Crests.width, Crests.height, detail, Sparks.pacer())
		Crests.all[id].paint(sheet)
		painted[id] = Sparks.picture(sheet) or false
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
	local glint = Sparks.look("glint")
	if calm or not glint then
		return nil
	end
	-- Four glints wander over the crest, each to a new spot when it has faded.
	local stars = {}
	for i = 1, 4 do
		local star = image(glint)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromOffset(0, 0)
		star.ZIndex = 4
		stars[i] = star
	end
	return function(t: number)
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
