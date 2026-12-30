--!strict
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Marks = require(script.Parent.Marks)
local Sound = require(script.Parent.Sound)
local UI = {}
local rgb = Color3.fromHex

-- Warm brown pencil on cream paper. `line` is the lighter pencil for outlines, `shadow` the soft drop shadow.
UI.ink = rgb("5E4238")
UI.ink2 = rgb("70544A")
UI.muted = rgb("806659")
UI.line = rgb("94735F")
UI.shadow = rgb("C7A98C")
UI.paper = rgb("FFF8EA")
UI.warm = rgb("F9E9CF")
UI.white = rgb("FFFFFF")
UI.coral = rgb("FF8266")
UI.mint = rgb("62DDBC")
UI.gold = rgb("FFD04F")
UI.sky = rgb("7CC0FF")
UI.red = rgb("D63A54")
UI.faint = rgb("EDDFC9")
UI.lilac = rgb("CDB4FF")
-- Pink marks the main action of a page, orange something new to look at.
UI.pink = rgb("E9558A")
UI.orange = rgb("FFA13D")
UI.leaf = rgb("83C35B")
UI.grass = rgb("C4E99B")
UI.moss = rgb("4B7F36")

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
	s.Color = color or UI.line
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
	local shadow = UI.box(parent, x, y + 5, width, height, UI.shadow, r)
	shadow.Name = "PrintShadow"
	local panel = UI.box(parent, x, y, width, height, color or UI.paper, r)
	UI.outline(panel, 2.5)
	return panel
end

-- Nanum Gothic covers Hangul, Latin and digits in one weight. Fredoka is only for the Latin logo.
UI.font = Font.new("rbxassetid://12187361718", Enum.FontWeight.ExtraBold)
UI.logoFont = Font.fromEnum(Enum.Font.FredokaOne)

-- TextScaled combined with UITextSizeConstraint collapsed to the minimum size on real clients,
-- so the size is measured here and set explicitly.
function UI.fit(label: TextLabel, limit: number)
	local w, h = label.Size.X.Offset, label.Size.Y.Offset
	local size = math.max(9, math.min(limit, math.floor(h * 0.96)))
	if label.Text ~= "" then
		local bounds = TextService:GetTextSize(label.Text, size, Enum.Font.GothamBold, Vector2.new(4096, 4096))
		local lines = if label.TextWrapped then math.max(1, math.floor(h / (size * 1.15))) else 1
		local room = w * lines * (if lines > 1 then 0.88 else 0.98)
		if bounds.X > room then
			size = math.max(9, math.floor(size * room / bounds.X))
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
	label.Text = value
	label.TextColor3 = color or UI.ink
	label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	label.FontFace = UI.font
	UI.place(label, x, y, w, h)
	UI.fit(label, size)
	label:GetPropertyChangedSignal("Text"):Connect(function()
		UI.fit(label, size)
	end)
	label:GetPropertyChangedSignal("Size"):Connect(function()
		UI.fit(label, size)
	end)
	label.Parent = parent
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

-- Five petals of plain circles. It decorates green headers and the menu lawn.
function UI.flower(parent: Instance, x: number, y: number, size: number, color: Color3?): Frame
	local flower = UI.box(parent, x, y, size, size, nil)
	flower.Name = "Flower"
	local petal = size * 0.42
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 - math.pi / 2
		local px, py = size / 2 + math.cos(a) * size * 0.27, size / 2 + math.sin(a) * size * 0.27
		UI.box(flower, px - petal / 2, py - petal / 2, petal, petal, color or UI.white, petal / 2)
	end
	local heart = math.max(2, size * 0.26)
	UI.box(flower, (size - heart) / 2, (size - heart) / 2, heart, heart, UI.gold, heart / 2)
	return flower
end

-- Loose rows of outlined stars, like the inside of a sticker book.
function UI.stars(parent: Instance, w: number, h: number, color: Color3, clear: number)
	local pitch = math.max(92, math.sqrt(w * h / 70))
	local row = 0
	for y = pitch * 0.3, h, pitch * 0.72 do
		row += 1
		for x = if row % 2 == 0 then pitch * 0.15 else pitch * 0.65, w, pitch do
			local star = UI.text(parent, "☆", x - 18, y - 18, 36, 36, 30, color)
			star.Name = "PaperStar"
			star.TextTransparency = clear
			star.Rotation = (row * 37 + math.floor(x)) % 50 - 25
		end
	end
end

-- Something here can be collected.
function UI.dot(parent: Instance, x: number, y: number): Frame
	local dot = UI.box(parent, x, y, 16, 16, UI.orange, 8)
	dot.Name = "New"
	dot.ZIndex = 6
	UI.outline(dot, 2, UI.white)
	return dot
end

-- A crisp darker lip along the bottom edge makes a flat button read as a raised key.
function UI.shade(obj: GuiObject)
	local h = math.max(12, obj.Size.Y.Offset)
	local edge = 1 - (if h > 60 then 6 else 4.5) / h
	local lip = Color3.fromHex("DBCBBE")
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(edge - 0.004, Color3.new(1, 1, 1)),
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
		UI.stars(back, back.Size.X.Offset, back.Size.Y.Offset, UI.white, 0.45)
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

-- Position map with the viewer's own region highlighted.
function UI.minimap(parent: Instance, x: number, y: number, size: number, mode: number, slot: number, bots: boolean?)
	local tile = UI.box(parent, x, y, size, size, UI.ink, 5)
	local unit = (size - 6) / 2
	local th = if mode == 2 then size - 4 else unit
	for i = 1, mode do
		local dx = (i - 1) % 2 * (unit + 2)
		local dy = math.floor((i - 1) / 2) * (unit + 2)
		local mine = i == slot
		local color = if mine then UI.gold elseif bots then UI.lilac else UI.paper
		local block = UI.box(tile, dx + 2, dy + 2, unit, th, color, 3)
		UI.text(block, if mine then "나" elseif bots then "봇" else "?", 1, 0, unit - 2, th, 18)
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
	-- Bars are pills. Square tiles and tall cards keep a gentler corner.
	UI.corner(b, if w > h * 1.7 and h <= 60 then h / 2 else math.min(18, h / 3))
	UI.outline(b, 2)
	UI.shade(b)
	local fg = if color == UI.ink or color == UI.pink then UI.white else UI.ink
	if mark then
		if caption == "" then
			local size = math.floor(math.clamp(h * 0.46, 18, 30))
			UI.mark(b, mark, (w - size) / 2, (h - size) / 2 - 2, size, fg)
		elseif w < 72 then
			local size = math.floor(math.clamp(h * 0.38, 17, 30))
			local line = math.floor(math.clamp(h * 0.24, 12, 16))
			local top = math.max(4, math.floor((h - size - line - 6) / 2))
			UI.mark(b, mark, (w - size) / 2, top, size, fg)
			UI.text(b, caption, 2, top + size + 1, w - 4, line + 2, line, fg)
		else
			-- Centre the icon and caption together instead of pinning the icon to the edge.
			local size = if h > 52 then 24 else 20
			local limit = if h > 48 then 20 else 17
			local bounds = TextService:GetTextSize(caption, limit, Enum.Font.GothamBold, Vector2.new(4096, 4096))
			local span = math.min(w - 16, size + 8 + bounds.X + 4)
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
		edge.Thickness = if on then 3.5 else 2
		edge.Color = if on then UI.ink else UI.line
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
	accent: Color3?
): (Frame, number, number)
	local w = math.min(app.w - 22, width)
	local h = math.min(app.h - 20, height)
	UI.backdrop(app, UI.ink, true).BackgroundTransparency = 0.4
	local shade = UI.box(app.root, 0, 0, app.w, app.h, nil)
	local panel = UI.card(shade, (app.w - w) / 2, (app.h - h) / 2, w, h, UI.paper, 22)
	-- Grass header band. The lower strip squares off its rounded bottom corners.
	local band = accent or UI.leaf
	UI.box(panel, 0, 0, w, 57, band, 20)
	UI.box(panel, 0, 32, w, 25, band)
	UI.box(panel, 0, 57, w, 2.5, UI.line)
	local span = math.min(w - 88, TextService:GetTextSize(title, 24, Enum.Font.GothamBold, Vector2.new(4096, 4096)).X)
	UI.flower(panel, 14, 10, 20)
	UI.flower(panel, 33, 31, 13)
	UI.flower(panel, 60 + span, 12, 15)
	local heading = UI.text(panel, title, 52, 4, w - 120, 50, 24, UI.white, true)
	UI.sticker(heading, 2.5, if accent then UI.ink else UI.moss)
	UI.button(panel, "", w - 53, 6, 44, 44, UI.paper, close, "close")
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
