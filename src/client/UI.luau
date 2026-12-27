--!strict
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Marks = require(script.Parent.Marks)
local Sound = require(script.Parent.Sound)
local UI = {}
local rgb = Color3.fromHex

UI.ink = rgb("28263D")
UI.ink2 = rgb("46435F")
UI.muted = rgb("625E75")
UI.paper = rgb("FFFAEA")
UI.warm = rgb("F5EBCF")
UI.white = rgb("FFFFFF")
UI.coral = rgb("FF896A")
UI.mint = rgb("73E3C5")
UI.gold = rgb("FFDA65")
UI.sky = rgb("A0CCFE")
UI.red = rgb("A82244")
UI.faint = rgb("E3DCCF")
UI.lilac = rgb("D9C1FF")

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
	local r = radius or 14
	local shadow = UI.box(parent, x + 2, y + 4, width, height, UI.ink, r)
	shadow.Name = "PrintShadow"
	local panel = UI.box(parent, x, y, width, height, color or UI.paper, r)
	UI.outline(panel, 2.5)
	return panel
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
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = 8
	limit.Parent = label
	UI.place(label, x, y, w, h)
	label.Parent = parent
	return label
end

function UI.mark(parent: Instance, name: string, x: number, y: number, size: number, color: Color3?)
	local holder = UI.box(parent, x, y, size, if name == "cat" then size * 0.75 else size, nil)
	holder.Name = name
	Marks(holder, name, color or UI.ink)
	return holder
end

-- A soft vertical shade that keeps flat paper buttons from looking like plain rectangles.
function UI.shade(obj: GuiObject)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.72, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHex("DDD8E2")),
	})
	gradient.Parent = obj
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
	UI.corner(b, math.min(13, h / 4))
	UI.outline(b, 2)
	UI.shade(b)
	local fg = if color == UI.ink then UI.paper else UI.ink
	local offset = 0
	if mark then
		if caption == "" then
			UI.mark(b, mark, (w - 20) / 2, (h - 20) / 2, 20, fg)
		elseif w < 72 then
			UI.mark(b, mark, (w - 17) / 2, 5, 17, fg)
			UI.text(b, caption, 2, 23, w - 4, h - 24, 12, fg)
		else
			UI.mark(b, mark, 10, (h - 18) / 2, 18, fg)
			offset = 27
		end
	end
	if caption ~= "" and (not mark or w >= 72) then
		UI.text(b, caption, offset + 4, 3, w - offset - 8, h - 6, if h > 48 then 20 else 16, fg)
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
		edge.Thickness = if on then 3.5 else 1.5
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

function UI.modal(app: any, title: string, width: number, height: number, close: () -> ()): (Frame, number, number)
	local w = math.min(app.w - 22, width)
	local h = math.min(app.h - 20, height)
	local shade = UI.box(app.root, 0, 0, app.w, app.h, UI.ink)
	shade.BackgroundTransparency = 0.25
	shade.Active = true
	local panel = UI.card(shade, (app.w - w) / 2, (app.h - h) / 2, w, h)
	UI.text(panel, title, 17, 8, w - 84, 44, 22, nil, true)
	UI.button(panel, "", w - 54, 8, 44, 44, UI.white, close, "close")
	UI.box(panel, 12, 58, w - 24, 2, UI.ink)
	-- Animate only on opening. The same page is rebuilt whenever its data changes.
	local key = app.page .. (if app.report then "/report" else "")
	if app.modal ~= key and not app.settings.reduce then
		local home = shade.Position
		shade.Position = home + UDim2.fromOffset(0, 26)
		shade.BackgroundTransparency = 1
		TweenService:Create(shade, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = home,
			BackgroundTransparency = 0.25,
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
