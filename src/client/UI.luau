--!strict
local T = require(script.Parent.Locale).text
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Marks = require(script.Parent.Marks)
local Sound = require(script.Parent.Sound)
local UI = {}
local rgb = Color3.fromHex

UI.ink = rgb("242143")
UI.ink2 = rgb("46435F")
UI.muted = rgb("625E75")
UI.paper = rgb("FFFBF2")
UI.warm = rgb("F5EBCF")
UI.white = rgb("FFFFFF")
UI.coral = rgb("FF867C")
UI.mint = rgb("54E3C9")
UI.gold = rgb("FFD451")
UI.sky = rgb("7CC0FF")
UI.red = rgb("D63A54")
UI.faint = rgb("E3DCCF")
UI.lilac = rgb("CABEFD")

function UI.place(obj: GuiObject, x: number, y: number, w: number, h: number)
	obj.Position = UDim2.fromOffset(math.round(x), math.round(y))
	obj.Size = UDim2.fromOffset(math.max(1, math.round(w)), math.max(1, math.round(h)))
end

function UI.corner(obj: GuiObject, radius: number): UICorner
	local edge = Instance.new("UICorner")
	edge.CornerRadius = UDim.new(0, radius)
	edge.Parent = obj
	return edge
end

function UI.outline(obj: GuiObject, width: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color or UI.ink
	s.Thickness = width
	s.Parent = obj
	return s
end

function UI.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?, r: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "Paper"
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or UI.white
	f.BackgroundTransparency = if color then 0 else 1
	UI.place(f, x, y, w, h)
	if r and r > 0 then
		UI.corner(f, r)
	end
	f.Parent = parent
	return f
end

function UI.card(
	parent: Instance,
	x: number,
	y: number,
	width: number,
	height: number,
	color: Color3?,
	radius: number?
): Frame
	local r = radius or 18
	local shadow = UI.box(parent, x + 2, y + 4, width, height, UI.ink, r)
	shadow.Name = "PrintShadow"
	shadow.BackgroundTransparency = 0.18
	local panel = UI.box(parent, x, y, width, height, color or UI.paper, r)
	UI.outline(panel, 3)
	return panel
end

-- Nanum Gothic covers Hangul, Latin and digits in one weight. Fredoka is only for the Latin logo.
UI.font = Font.new("rbxassetid://12187361718", Enum.FontWeight.ExtraBold)
UI.logoFont = Font.fromEnum(Enum.Font.FredokaOne)

-- Gotham's Hangul fallback reports much narrower text than the Nanum face in Studio.
-- Measure a one-em box per Korean glyph and use the engine for Latin text and numbers.
local function textWidth(text: string, size: number): number
	local latin, korean = text:gsub("[\234-\237][\128-\191][\128-\191]", "")
	return korean * size + TextService:GetTextSize(latin, size, Enum.Font.GothamBold, Vector2.new(4096, 4096)).X
end

-- Room for a name in one line. Nanum draws Latin letters and digits wider than the font they are measured with.
function UI.lineWidth(text: string, size: number): number
	local latin, korean = text:gsub("[\234-\237][\128-\191][\128-\191]", "")
	return math.ceil(korean * size + textWidth(latin, size) * 1.25)
end

-- How many lines the words take. Lines break only between words, so the ends of lines stay partly empty.
-- Widths are in letters: `room` is the length of a line.
local function wrapped(words: { number }, room: number): number
	local lines, at = 1, 0
	for _, word in ipairs(words) do
		local gap = if at > 0 then 0.32 else 0
		if at + gap + word <= room then
			at += gap + word
		else
			if at > 0 then
				lines += 1
			end
			-- A word longer than a line breaks inside.
			local more = math.max(0, math.ceil(word / room) - 1)
			lines += more
			at = word - more * room
		end
	end
	return lines
end

-- TextScaled combined with UITextSizeConstraint collapsed to the minimum size on real clients,
-- so the size is measured here and set explicitly.
function UI.fit(label: TextLabel, limit: number)
	-- The label keeps this size when its text or its frame changes later.
	label:SetAttribute("Limit", limit)
	local w, h = label.Size.X.Offset, label.Size.Y.Offset
	local size = math.max(9, math.min(limit, math.floor(h * 0.96)))
	if label.Text ~= "" and label.TextWrapped then
		local words = {}
		for word in label.Text:gmatch("%S+") do
			table.insert(words, textWidth(word, 100) / 100)
		end
		while size > 9 and wrapped(words, w * 0.96 / size) > math.max(1, math.floor(h / (size * 1.18))) do
			size -= 1
		end
	elseif label.Text ~= "" then
		local width = textWidth(label.Text, size)
		if width > w * 0.98 then
			size = math.max(9, math.floor(size * w * 0.98 / width))
		end
	end
	label.TextSize = size
end

function UI.text(
	parent: Instance,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3?,
	left: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Caption"
	label.BackgroundTransparency = 1
	label.AutoLocalize = false
	label.Text = value
	label.TextColor3 = color or UI.ink
	label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	label.FontFace = UI.font
	UI.place(label, x, y, w, h)
	UI.fit(label, size)
	label:GetPropertyChangedSignal("Text"):Connect(function()
		UI.fit(label, label:GetAttribute("Limit") or size)
	end)
	label:GetPropertyChangedSignal("Size"):Connect(function()
		UI.fit(label, label:GetAttribute("Limit") or size)
	end)
	-- Recheck after the font loads. Very long display names must stay within their chips.
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

-- Story prompts can wrap inside the existing safe area without shrinking the canvas.
function UI.wrap(label: TextLabel, maximum: number): TextLabel
	label.TextTruncate = Enum.TextTruncate.None
	label.TextWrapped = true
	UI.fit(label, maximum)
	return label
end

-- Fat outlined lettering for the logo, countdowns and big moments.
function UI.sticker(label: TextLabel, thickness: number, color: Color3?): TextLabel
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Color = color or UI.ink
	edge.Thickness = thickness
	edge.Parent = label
	return label
end

function UI.mark(parent: Instance, name: string, x: number, y: number, size: number, color: Color3?)
	local holder = UI.box(parent, x, y, size, if name == "cat" then size * 0.75 else size, nil)
	holder.Name = name
	Marks(holder, name, color or UI.ink)
	return holder
end

-- A crisp darker lip along the bottom edge makes a flat button read as a raised key.
function UI.shade(obj: GuiObject)
	local h = math.max(12, obj.Size.Y.Offset)
	local edge = 1 - (if h > 60 then 6 else 4.5) / h
	local lip = Color3.fromHex("C5BFDA")
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.32, UI.white),
		ColorSequenceKeypoint.new(edge - 0.004, rgb("F3F0FA")),
		ColorSequenceKeypoint.new(edge, lip),
		ColorSequenceKeypoint.new(1, lip),
	})
	gradient.Parent = obj
end

-- Full-screen page background. It bleeds under the top bar and any notch, which the safe area leaves bare.
function UI.backdrop(app: any, color: Color3, plain: boolean?): Frame
	local bleed = 100
	local back = UI.box(app.root, -bleed, -bleed, app.w + bleed * 2, app.h + bleed * 2, color)
	back.Name = "Backdrop"
	back.Active = true
	back.ClipsDescendants = true
	if not plain then
		-- A cool wash and oversized print motifs frame the page, leaving the centre quiet.
		local wash = Instance.new("UIGradient")
		wash.Rotation = 55
		wash.Color = ColorSequence.new(UI.white, rgb("C9C1FA"))
		wash.Parent = back
		for i, spot in ipairs({ { 0, 0.1, 260 }, { 1, 0.78, 320 }, { 0.12, 1, 180 }, { 0.89, 0, 156 } }) do
			local d = spot[3]
			local x, y = bleed + app.w * spot[1], bleed + app.h * spot[2]
			local ring = UI.box(back, x - d / 2, y - d / 2, d, d, nil, d / 2)
			UI.outline(ring, d * 0.14, UI.white).Transparency = 0.8
			for k = 1, 3 do
				local dot = UI.box(back, x + (k - 2) * 21, y + math.sin(i + k) * 18, 11, 11, UI.white, 6)
				dot.BackgroundTransparency = 0.38
			end
		end
	end
	return back
end

-- Round avatar headshot. Accounts without one simply show the backing circle.
function UI.portrait(parent: Instance, userId: number, x: number, y: number, size: number): ImageLabel
	local photo = Instance.new("ImageLabel")
	photo.Name = "Portrait"
	photo.BackgroundColor3 = UI.white
	photo.BorderSizePixel = 0
	photo.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
	UI.place(photo, x, y, size, size)
	UI.corner(photo, size / 2)
	photo.Parent = parent
	return photo
end

-- Position map with the viewer's own region highlighted. `bots` is true for every other seat, or a list of seats.
function UI.minimap(parent: Instance, x: number, y: number, size: number, mode: number, slot: number, bots: any)
	local tile = UI.box(parent, x, y, size, size, UI.ink, 5)
	local unit = (size - 6) / 2
	local th = if mode == 2 then size - 4 else unit
	for i = 1, mode do
		local dx = (i - 1) % 2 * (unit + 2)
		local dy = math.floor((i - 1) / 2) * (unit + 2)
		local mine = i == slot
		local bot = bots == true or (type(bots) == "table" and table.find(bots, i) ~= nil)
		local color = if mine then UI.gold elseif bot then UI.lilac else UI.paper
		local block = UI.box(tile, dx + 2, dy + 2, unit, th, color, 3)
		UI.text(block, if mine then T("나") elseif bot then T("봇") else "?", 1, 0, unit - 2, th, 18)
	end
end

-- Text buttons use native Activated for keyboard, mouse and touch. Hit areas are independent of icon size.
function UI.button(
	parent: Instance,
	caption: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	action: () -> (),
	mark: string?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = if caption == "" then (mark or "Action") else caption
	b.BackgroundColor3 = color
	b.AutoButtonColor = false
	b.Text = ""
	b.BorderSizePixel = 0
	UI.place(b, x, y, w, h)
	-- Scale from the middle so hover and press do not drag the button sideways.
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position += UDim2.fromOffset(b.Size.X.Offset / 2, b.Size.Y.Offset / 2)
	UI.corner(b, math.min(18, h / 3))
	UI.outline(b, 2.5)
	UI.shade(b)
	local fg = if color == UI.ink then UI.paper else UI.ink
	if mark then
		if caption == "" then
			local size = math.floor(math.clamp(h * 0.46, 18, 30))
			UI.mark(b, mark, (w - size) / 2, (h - size) / 2 - 2, size, fg)
		elseif w < 74 then
			local size = math.floor(math.clamp(h * 0.38, 17, 30))
			local line = math.floor(math.clamp(h * 0.24, 12, 16))
			local top = math.max(4, math.floor((h - size - line - 6) / 2))
			UI.mark(b, mark, (w - size) / 2, top, size, fg)
			UI.text(b, caption, 2, top + size + 1, w - 4, line + 2, line, fg)
		else
			-- Centre the icon and caption together instead of pinning the icon to the edge.
			local size = if h > 52 then 24 else 20
			local limit = if h > 48 then 20 else 17
			local span = math.min(w - 12, size + 8 + textWidth(caption, limit) + 5)
			local start = math.floor((w - span) / 2)
			UI.mark(b, mark, start, (h - size) / 2 - 2, size, fg)
			UI.text(b, caption, start + size + 8, 0, span - size - 8, h - 5, limit, fg, true)
		end
	end
	if caption ~= "" and not mark then
		UI.text(b, caption, 4, 0, w - 8, h - 5, if h > 48 then 20 else 17, fg)
	end
	local scale = Instance.new("UIScale")
	scale.Parent = b
	local function tween(to: number)
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = to }):Play()
	end
	b.MouseEnter:Connect(function()
		if UserInputService.MouseEnabled then
			tween(1.03)
		end
	end)
	b.MouseButton1Down:Connect(function()
		tween(0.94)
	end)
	b.MouseButton1Up:Connect(function()
		tween(1)
	end)
	b.MouseLeave:Connect(function()
		tween(1)
	end)
	b.Activated:Connect(function()
		tween(1)
		Sound.play("click")
		action()
	end)
	b.Parent = parent
	return b
end

function UI.selected(button: GuiObject, on: boolean)
	local edge = button:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Thickness = if on then 4 else 2
		edge.Color = if on then UI.ink else UI.muted
	end
end

function UI.scroll(parent: Instance, x: number, y: number, w: number, h: number, canvasHeight: number): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ScrollBarImageColor3 = UI.muted
	s.ScrollBarThickness = 4
	s.CanvasSize = UDim2.fromOffset(0, canvasHeight)
	UI.place(s, x, y, w, h)
	s.Parent = parent
	return s
end

function UI.modal(
	app: any,
	title: string,
	width: number,
	height: number,
	close: () -> (),
	accent: Color3?,
	minHeight: number?
): (Frame, number, number)
	local fit = if minHeight then math.min(1, math.max(1, app.h - 20) / minHeight) else 1
	local w = math.min(math.floor((app.w - 22) / fit), width)
	local h = math.min(math.floor((app.h - 20) / fit), height)
	UI.backdrop(app, UI.ink, true).BackgroundTransparency = 0.4
	local shade = UI.box(app.root, 0, 0, app.w, app.h, nil)
	if fit < 1 then
		local scale = Instance.new("UIScale")
		scale.Scale = fit
		scale.Parent = shade
	end
	local panel = UI.card(shade, (app.w / fit - w) / 2, (app.h / fit - h) / 2, w, h, UI.paper, 22)
	-- Coloured header band. The lower strip squares off its rounded bottom corners.
	UI.box(panel, 0, 0, w, 57, accent or UI.gold, 20)
	UI.box(panel, 0, 32, w, 25, accent or UI.gold)
	UI.box(panel, 0, 57, w, 3, UI.ink)
	local crest = UI.box(panel, 12, 10, 37, 37, UI.ink, 13)
	local icon = ({
		shop = "shop",
		hall = "trophy",
		works = "works",
		settings = "settings",
		quiz = "quiz",
		quizReview = "quiz",
	})[app.page] or "star"
	UI.mark(crest, icon, 8, 8, 21, UI.white)
	UI.text(panel, title, 58, 4, if app.page == "hall" and w >= 440 then w - 312 else w - 124, 50, 24, nil, true)
	UI.button(panel, "", w - 53, 6, 44, 44, UI.white, close, "close")
	-- Animate only on opening. The same page is rebuilt whenever its data changes.
	local key = app.page .. (if app.report then "/report" else "")
	if app.modal ~= key and not app.settings.reduce then
		local home = shade.Position
		shade.Position = home + UDim2.fromOffset(0, 26)
		TweenService:Create(shade, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = home,
		}):Play()
	end
	app.modal = key
	return panel, w, h
end

function UI.time(deadline: number): (string, number)
	local remaining = math.max(0, math.ceil(deadline - workspace:GetServerTimeNow()))
	return string.format("00:%02d", remaining), remaining
end

return UI
