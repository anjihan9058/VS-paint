--!strict
-- Paints title pills. Name plates in the plaza and cards in the shop share this code.
local TextService = game:GetService("TextService")
local UI = require(script.Parent.UI)
local Plates = {}
local hex = Color3.fromHex

type Look = {
	fill: { string },
	text: string,
	edge: string,
	-- Outline around the letters.
	line: string?,
	stars: { string }?,
	motion: string?,
	mark: string?,
}

local looks: { [string]: Look } = {
	prism = {
		fill = { "9AF7EC", "B6ACFF", "FFB3D7" },
		text = "FFFFFF",
		line = "493576",
		edge = "493576",
		mark = "star",
		stars = { "FFFFFF", "FFE190" },
		motion = "shine",
	},
	mint = { fill = { "8CF0CF", "3CC9A6" }, text = "FFFFFF", line = "146B58", edge = "146B58" },
	candy = { fill = { "FFB3CC", "FF6F9F" }, text = "FFFFFF", line = "9C2F5C", edge = "9C2F5C" },
	ember = {
		fill = { "FFC24B", "FF7A3C", "E8405A" },
		text = "FFFFFF",
		line = "8A1F3A",
		edge = "8A1F3A",
		motion = "sway",
	},
	gold = {
		fill = { "3A356B", "231F47" },
		text = "FFD75E",
		edge = "FFC83D",
		stars = { "FFE9A6" },
		motion = "shine",
	},
	crown = {
		fill = { "FFF1B0", "FFC62E", "F09A1A" },
		text = "FFFFFF",
		line = "7A3E08",
		edge = "7A3E08",
		stars = { "FFFFFF", "FFE27A" },
		motion = "sway",
		mark = "crown",
	},
	galaxy = {
		fill = { "2A1A6E", "7B45DB", "2F7DE8" },
		text = "FFFFFF",
		line = "1B1147",
		edge = "1B1147",
		stars = { "FFFFFF", "FFE27A", "A8E4FF" },
		motion = "sway",
	},
	rainbow = {
		fill = { "FFFFFF" },
		text = "FFFFFF",
		line = "2B2845",
		edge = "2B2845",
		stars = { "FFFFFF" },
		motion = "rainbow",
	},
	split = { fill = { "FF9A52", "76B4FF" }, text = "FFFFFF", line = "2B2845", edge = "2B2845", motion = "halves" },
	facet = {
		fill = { "FFC845", "FF9A52", "5AA9F7", "4FCFAE", "B48CF2" },
		text = "FFFFFF",
		line = "2B2845",
		edge = "2B2845",
		motion = "facets",
	},
}

-- Equal bands with hard edges, for the two-colour cat and the cubist.
local function blocks(fill: { string }, soft: number): ColorSequence
	local keys = {}
	for i, tone in ipairs(fill) do
		table.insert(keys, ColorSequenceKeypoint.new(if i == 1 then 0 else (i - 1) / #fill + soft, hex(tone)))
		table.insert(keys, ColorSequenceKeypoint.new(if i == #fill then 1 else i / #fill, hex(tone)))
	end
	return ColorSequence.new(keys)
end

local function blend(fill: { string }): ColorSequence
	if #fill == 1 then
		return ColorSequence.new(hex(fill[1]))
	end
	local keys = {}
	for i, tone in ipairs(fill) do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#fill - 1), hex(tone)))
	end
	return ColorSequence.new(keys)
end

local function rainbow(t: number): ColorSequence
	local keys = {}
	for i = 0, 6 do
		table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 7 - t * 0.22) % 1, 0.62, 1)))
	end
	return ColorSequence.new(keys)
end

function Plates.width(text: string, size: number): number
	local bounds = TextService:GetTextSize(text, size, Enum.Font.GothamBold, Vector2.new(4096, 4096))
	return math.ceil(bounds.X)
end

-- Draws a pill centred on (x, y) and returns its animation, if the style has one.
function Plates.draw(
	parent: Instance,
	item: any,
	x: number,
	y: number,
	limit: number,
	tall: number,
	calm: boolean?
): ((number) -> ())?
	local look = looks[item.style or ""]
	local size = math.floor(tall * 0.58)
	local mark = look and look.mark
	local side = if mark then tall * 0.62 + 8 else 0
	local wide = math.floor(math.min(limit, Plates.width(item.label, size) + tall * 0.95 + side))
	local left, top = x - wide / 2, y - tall / 2
	local shadow = UI.box(parent, left, top + 3, wide, tall, UI.ink, tall / 2)
	shadow.BackgroundTransparency = 0.35
	local pill = UI.box(parent, left, top, wide, tall, if look then UI.white else hex(item.tint), tall / 2)
	pill.Name = "Title"
	UI.outline(pill, 3, if look then hex(look.edge) else UI.ink)
	if mark then
		UI.mark(pill, mark, tall * 0.34, tall * 0.2, tall * 0.6, if look then hex(look.edge) else UI.ink)
	end
	local ink = if look then hex(look.text) else UI.ink
	local caption = UI.text(pill, item.label, tall * 0.3 + side, 0, wide - tall * 0.6 - side, tall - 1, size, ink)
	if not look then
		return nil
	end
	if look.line then
		UI.sticker(caption, math.max(1.5, tall / 17), hex(look.line))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = if look.motion == "rainbow" or look.motion == "facets"
		then 12
		elseif look.motion == "halves" then 0
		else 90
	gradient.Color = if look.motion == "halves"
		then blocks(look.fill, 0.002)
		elseif look.motion == "facets" then blocks(look.fill, 0.004)
		elseif look.motion == "rainbow" then rainbow(0)
		else blend(look.fill)
	gradient.Parent = pill
	if look.motion == "sway" then
		gradient.Rotation = 20
	end

	local shine: UIGradient? = nil
	if look.motion == "shine" then
		local glow = Instance.new("UIGradient")
		glow.Rotation = 18
		glow.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("FFC83D")),
			ColorSequenceKeypoint.new(0.42, hex("FFD75E")),
			ColorSequenceKeypoint.new(0.5, hex("FFFFFF")),
			ColorSequenceKeypoint.new(0.58, hex("FFD75E")),
			ColorSequenceKeypoint.new(1, hex("FFC83D")),
		})
		glow.Parent = caption
		caption.TextColor3 = UI.white
		shine = glow
	end
	-- Small rotated squares twinkle along the edge of the pill.
	local stars = {}
	for i = 1, if look.stars then 7 else 0 do
		local tones = look.stars :: { string }
		local a = i / 7 * math.pi * 2 + 0.4
		local star = UI.box(parent, 0, 0, 6, 6, hex(tones[(i - 1) % #tones + 1]))
		star.Name = "Star"
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromOffset(x + math.cos(a) * (wide / 2 + 3), y + math.sin(a) * (tall / 2 + 3))
		star.Rotation = 45
		star.ZIndex = 4
		stars[i] = star
	end
	if calm then
		return nil
	end
	return function(t: number)
		if look.motion == "rainbow" then
			gradient.Color = rainbow(t)
		elseif look.motion == "sway" then
			gradient.Offset = Vector2.new(math.sin(t * 1.4) * 0.28, 0)
		end
		if shine then
			shine.Offset = Vector2.new((t * 0.55) % 2.4 - 1.2, 0)
		end
		for i, star in ipairs(stars) do
			local glow = math.max(0, math.sin(t * 2.6 + i * 2.1))
			local wideness = 2 + glow * tall * 0.2
			star.Size = UDim2.fromOffset(wideness, wideness)
			star.BackgroundTransparency = 1 - glow
		end
	end
end

return Plates
