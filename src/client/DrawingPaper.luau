--!strict
local T = require(script.Parent.Locale).text
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Math = require(Shared.CanvasMath)
local Challenge = require(Shared.Challenge)
local Layout = require(Shared.DrawingLayout)
local UI = require(script.Parent.UI)
local Renderer = require(script.Parent.CanvasRenderer)
local Sound = require(script.Parent.Sound)
local Paper = {}
local function guides(sheet: Frame, r: any, mode: number, slot: number): Frame
	local grid = UI.box(sheet, 0, 0, r.w, r.h, nil)
	grid.ZIndex = 3
	local rows = 8
	for i = 1, rows - 1 do
		local y = r.h * i / rows
		UI.box(grid, 0, y, r.w, 1, UI.ink).BackgroundTransparency = 0.83
		local edge = if slot % 2 == 1 then r.w + 2 else -7
		UI.box(sheet, edge, y, 5, if i == rows / 2 then 3 else 1, if i == rows / 2 then UI.coral else UI.ink)
	end
	for i = 1, 7 do
		local x = r.w * i / 8
		UI.box(grid, x, 0, 1, r.h, UI.ink).BackgroundTransparency = 0.83
		if mode == 4 then
			local edge = if slot <= 2 then r.h + 2 else -7
			UI.box(sheet, x, edge, if i == 4 then 3 else 1, 5, if i == 4 then UI.coral else UI.ink)
		end
	end
	return grid
end

-- Shows exactly which pixels the next stamp will cover.

local function brushCursor(layer: Frame, doc: any, layout: any): any
	local ring = UI.box(layer, 0, 0, 1, 1, nil)
	ring.Name = "Cursor"
	ring.Visible = false
	UI.outline(ring, 1.5, UI.ink)
	local inner = UI.box(ring, 0, 0, 1, 1, nil)
	inner.Position = UDim2.fromOffset(1, 1)
	inner.Size = UDim2.new(1, -2, 1, -2)
	UI.outline(inner, 1, UI.white)
	local round = UI.corner(ring, 0)
	local inside = UI.corner(inner, 0)
	local cursor: any = { hideAt = nil }
	function cursor.show(point: number, hideAt: number?)
		local size = if doc.tool == "fill" or doc.tool == "picker" then 1 else doc.size
		local start = math.floor((size - 1) / 2)
		local x, y = point % 128 - start, math.floor(point / 128) - start
		local diamond = doc.tool == "diamond"
		local diameter = if diamond then size / math.sqrt(2) else size
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale((x + size / 2) / 128, (y + size / 2) / 128)
		ring.Size = UDim2.fromScale(diameter / 128, diameter / 128)
		ring.Rotation = if diamond then 45 else 0
		round.CornerRadius = UDim.new(if doc.tool == "marker" or diamond then 0 else 0.5, 0)
		inside.CornerRadius = round.CornerRadius
		ring.Visible = not doc.lock and doc.tool ~= "move"
		cursor.hideAt = hideAt
	end
	function cursor.hide()
		ring.Visible = false
		cursor.hideAt = nil
	end
	function cursor.step()
		if doc.previewSize then
			doc.previewSize = false
			local dx, dy = Layout.offset(layout, doc.panX, doc.panY)
			local point =
				Math.point(layout.sheet.w / 2 - dx, layout.sheet.h / 2 - dy, layout.paperWidth, layout.paperHeight)
			cursor.show(point, os.clock() + 0.55)
		end
		if doc.lock or (cursor.hideAt and os.clock() >= cursor.hideAt) then
			cursor.hide()
		end
	end
	return cursor
end

local function connectInput(
	layer: Frame,
	doc: any,
	cursor: any,
	resize: (number) -> (),
	pan: (number, number) -> ()
): () -> ()
	local pointer: InputObject? = nil
	local moving: Vector3? = nil
	local function point(input: InputObject)
		local p = input.Position
		local origin, size = layer.AbsolutePosition, layer.AbsoluteSize
		local window = layer.Parent.Parent :: Frame
		local start, span = window.AbsolutePosition, window.AbsoluteSize
		local x = math.clamp(p.X, start.X, start.X + span.X - 0.01)
		local y = math.clamp(p.Y, start.Y, start.Y + span.Y - 0.01)
		return Math.point(x - origin.X, y - origin.Y, size.X, size.Y)
	end
	local function finish()
		moving = nil
		pointer = nil
		doc.finish()
	end
	layer.Active = true
	layer.ClipsDescendants = true
	layer.InputChanged:Connect(function(input)
		if doc.tool == "move" or moving then
			cursor.hide()
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			cursor.show(point(input))
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not pointer then
			resize(if input.Position.Z > 0 then 1 else -1)
			cursor.show(point(input))
		end
	end)
	layer.MouseLeave:Connect(function()
		if not pointer then
			cursor.hide()
		end
	end)
	layer.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if
			not pointer
			and doc.zoom
			and (
				t == Enum.UserInputType.MouseButton2
				or (doc.tool == "move" and (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1))
			)
		then
			pointer = input
			moving = input.Position
			cursor.hide()
			return
		end
		if t == Enum.UserInputType.MouseButton2 and not pointer then
			doc.pick(point(input))
			return
		end
		if pointer or doc.lock or (t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch) then
			return
		end
		pointer = input
		if doc.tool == "fill" then
			Sound.play("fill")
		end
		doc.panelOpen = false
		doc.start(point(input))
		cursor.show(point(input))
	end)
	local move = Input.InputChanged:Connect(function(input)
		local held = pointer
		if not held then
			return
		end
		if
			held == input
			or (
				(
					held.UserInputType == Enum.UserInputType.MouseButton1
					or held.UserInputType == Enum.UserInputType.MouseButton2
				) and input.UserInputType == Enum.UserInputType.MouseMovement
			)
		then
			if moving then
				local delta = input.Position - moving
				pan(delta.X, delta.Y)
				moving = input.Position
				return
			end
			doc.drag(point(input))
			cursor.show(point(input))
		end
	end)
	local release = Input.InputEnded:Connect(function(input)
		local held = pointer
		if
			held
			and (
				held == input
				or (held.UserInputType == Enum.UserInputType.MouseButton2 and input.UserInputType == held.UserInputType)
				or (
					held.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseButton1
				)
			)
		then
			if not moving and input.UserInputState ~= Enum.UserInputState.Cancel then
				doc.drag(point(input))
			end
			if held.UserInputType == Enum.UserInputType.Touch then
				cursor.hide()
			end
			finish()
		end
	end)
	local lost = Input.WindowFocusReleased:Connect(finish)
	return function()
		move:Disconnect()
		release:Disconnect()
		lost:Disconnect()
		finish()
	end
end

function Paper.mount(root: Frame, app: any, layout: any, bind: any)
	local doc, packet = app.doc, app.state
	local slot, mode = packet.region, packet.mode
	local sheetRect = layout.sheet
	UI.box(root, sheetRect.x + 2, sheetRect.y + 4, sheetRect.w, sheetRect.h, UI.ink).BackgroundTransparency = 0.75
	local window = UI.box(root, sheetRect.x, sheetRect.y, sheetRect.w, sheetRect.h, UI.white)
	window.Name = "PaperWindow"
	window.ClipsDescendants = doc.zoom
	UI.outline(window, 2, UI.ink)
	local sheet = UI.box(window, 0, 0, layout.paperWidth, layout.paperHeight, UI.white)
	sheet.Name = "DrawingPaper"
	local image = Renderer.new(sheet, 128, 128, app.settings.fallback)
	local grid = guides(sheet, { w = layout.paperWidth, h = layout.paperHeight }, mode, slot)
	grid.Visible = doc.grid
	local function indicator(x: number, y: number, width: number, height: number, color: Color3)
		local line = UI.box(sheet, x, y, width, height, color, 3)
		line.BackgroundTransparency = 0.25
		line.ZIndex = 4
	end
	if packet.challenge == 2 then
		indicator(layout.paperWidth / 2, 0, 1, layout.paperHeight, UI.sky)
		indicator(0, layout.paperHeight / 2, layout.paperWidth, 1, UI.sky)
	elseif packet.challenge == 3 then
		for _, mark in ipairs(Challenge.marks(slot, mode)) do
			local step = layout.paperWidth / 128
			local vertical = mark.x ~= 64
			indicator(
				if vertical then (if mark.x == 0 then 0 else layout.paperWidth - 5) else (mark.x - 8) * step,
				if vertical then (mark.y - 8) * step else (if mark.y == 0 then 0 else layout.paperHeight - 5),
				if vertical then 5 else 16 * step,
				if vertical then 16 * step else 5,
				Color3.fromHex("FF3684")
			)
		end
	end
	local layer = UI.box(sheet, 0, 0, layout.paperWidth, layout.paperHeight, nil)
	layer.Name = "DrawInput"
	layer.ZIndex = 7

	local focus, thumb
	local map = layout.map
	local extent = math.min(map.w, map.h) - 4
	local left, top = map.x + (map.w - extent) / 2, map.y + (map.h - extent) / 2
	if doc.zoom then
		thumb = UI.box(root, left, top, extent, extent, UI.white)
		thumb.Name = "Navigator"
		UI.outline(thumb, 1.5)
		if image.native() then
			local preview = image.label:Clone()
			preview.Parent = thumb
		end
		focus = UI.box(thumb, 0, 0, extent / 2, extent / 2, UI.sky)
		focus.BackgroundTransparency = 0.68
		UI.outline(focus, 2, UI.red)
	else
		UI.minimap(root, left, top, extent, mode, slot, packet.bots or packet.filled)
	end
	local function pan(dx: number, dy: number)
		doc.panX = math.clamp(doc.panX - dx / math.max(1, layout.paperWidth - sheetRect.w), 0, 1)
		doc.panY = math.clamp(doc.panY - dy / math.max(1, layout.paperHeight - sheetRect.h), 0, 1)
		local x, y = Layout.offset(layout, doc.panX, doc.panY)
		sheet.Position = UDim2.fromOffset(x, y)
		if focus then
			focus.Position = UDim2.fromScale(-x / layout.paperWidth, -y / layout.paperHeight)
		end
	end
	pan(0, 0)

	if thumb then
		local nav = thumb
		bind(nav, function(p: Vector3)
			doc.finish()
			local u = (p.X - nav.AbsolutePosition.X) / nav.AbsoluteSize.X
			local v = (p.Y - nav.AbsolutePosition.Y) / nav.AbsoluteSize.Y
			doc.panX, doc.panY = u * 2 - 0.5, v * 2 - 0.5
			pan(0, 0)
		end)
	end
	local cursor = brushCursor(layer, doc, layout)
	local disconnect = connectInput(layer, doc, cursor, function(delta: number)
		doc.resize(doc.size + delta)
	end, pan)
	local warned = false
	local rendered = 0
	local function update(): boolean
		grid.Visible = doc.grid
		cursor.step()
		if not doc.dirty or (not image.native() and os.clock() - rendered < 0.05) then
			return false
		end
		local step = image.write(doc.preview())
		if step > 1 and not warned then
			app.toast(T("기기 표시 한도로 축소해 보여요. 원본은 유지돼요."))
			warned = true
		end
		doc.dirty = false
		rendered = os.clock()
		return true
	end
	doc.dirty = true
	return update, disconnect
end
return Paper
