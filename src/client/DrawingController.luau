--!strict
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Math = require(Shared.CanvasMath)
local Challenge = require(Shared.Challenge)
local Layout = require(Shared.DrawingLayout)
local Palette = require(Shared.Palette)
local Topics = require(Shared.Topics)
local UI = require(script.Parent.UI)
local Renderer = require(script.Parent.CanvasRenderer)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Config = require(Shared.Config)
local Drawing = {}

local function guides(sheet: Frame, r: any, mode: number, slot: number): Frame
	local grid = UI.box(sheet, 0, 0, r.w, r.h, nil)
	grid.ZIndex = 3
	local rows = if mode == 2 then 16 else 8
	for i = 1, rows - 1 do
		local y = r.h * i / rows
		UI.box(grid, 0, y, r.w, 1, UI.ink).BackgroundTransparency = 0.83
		local edge = if slot % 2 == 1 then r.w + 3 else -9
		UI.box(sheet, edge, y, 6, if i == rows / 2 then 3 else 1, if i == rows / 2 then UI.coral else UI.ink)
	end
	for i = 1, 7 do
		local x = r.w * i / 8
		UI.box(grid, x, 0, 1, r.h, UI.ink).BackgroundTransparency = 0.83
		if mode == 4 then
			local edge = if slot <= 2 then r.h + 3 else -9
			UI.box(sheet, x, edge, if i == 4 then 3 else 1, 6, if i == 4 then UI.coral else UI.ink)
		end
	end
	return grid
end

-- Shows exactly which pixels the next stamp will cover.
local function brushCursor(layer: Frame, doc: any): any
	local ring = UI.box(layer, 0, 0, 1, 1, nil)
	ring.Name = "Cursor"
	ring.Visible = false
	UI.outline(ring, 1.5, UI.ink)
	local inner = UI.box(ring, 0, 0, 1, 1, nil)
	inner.Position = UDim2.fromOffset(1, 1)
	inner.Size = UDim2.new(1, -2, 1, -2)
	UI.outline(inner, 1, UI.white)
	local cursor: any = { hideAt = nil }
	function cursor.show(point: number, hideAt: number?)
		local unit, size = doc.unit, doc.size
		if doc.tool == "fill" or doc.tool == "picker" then
			size = unit
		end
		local start = math.floor((size - unit) / (2 * unit)) * unit
		ring.Position = UDim2.fromScale((point % 64 - start) / 64, (math.floor(point / 64) - start) / doc.board.height)
		ring.Size = UDim2.fromScale(size / 64, size / doc.board.height)
		ring.Visible = not doc.lock
		cursor.hideAt = hideAt
	end
	function cursor.hide()
		ring.Visible = false
		cursor.hideAt = nil
	end
	function cursor.step()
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
		return Math.point(x - origin.X, y - origin.Y, size.X, size.Y, doc.board.height, doc.unit)
	end
	local function finish()
		moving = nil
		pointer = nil
		doc.finish()
	end
	layer.Active = true
	layer.ClipsDescendants = true
	layer.InputChanged:Connect(function(input)
		if doc.moving or moving then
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
				or (doc.moving and (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1))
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

function Drawing.mount(app: any): any
	local doc, packet = app.doc, app.state
	local w, h = app.w, app.h
	local mode, slot = packet.mode, packet.region
	local layout = Layout.compute(w, h, mode, app.free, doc.zoom)
	local rect = Math.region(mode, slot)
	local sheetRect = layout.sheet
	UI.backdrop(app, app.tint("paper", Color3.fromHex("A9D6F0")))
	local root = UI.box(app.root, 0, 0, w, h, nil)
	-- Trays group the controls and separate them from the page.
	local trays = layout.trays
	local function tray(rects: { any }, pad: number)
		local x, y, right, bottom = math.huge, math.huge, 0, 0
		for _, r in ipairs(rects) do
			x, y = math.min(x, r.x), math.min(y, r.y)
			right, bottom = math.max(right, r.x + r.w), math.max(bottom, r.y + r.h)
		end
		UI.card(root, x - pad, y - pad, right - x + pad * 2, bottom - y + pad * 2, UI.paper, 20)
	end
	if layout.wide then
		local pad = if trays then 11 else 5
		tray({ layout.home, layout.topic, layout.minus, layout.plus }, pad)
		tray({ layout.clock, layout.map, layout.done }, pad)
	elseif not layout.wide then
		local y = layout.tools[1].y - 9
		UI.box(root, -100, y, w + 200, h - y + 100, UI.paper)
		UI.box(root, -100, y, w + 200, 3, UI.ink)
	end
	if layout.strip then
		UI.box(root, -100, -100, w + 200, 149, UI.paper)
		UI.box(root, -100, 49, w + 200, 5, UI.ink)
	end
	local track = UI.box(root, layout.bar.x, layout.bar.y, layout.bar.w, layout.bar.h, UI.faint, layout.wide and 2 or 0)
	local bar = UI.box(track, 0, 0, layout.bar.w, layout.bar.h, UI.mint, layout.wide and 2 or 0)
	local abort, wipe = false, false
	local exit = UI.button(root, "", layout.home.x, layout.home.y, 44, 44, UI.paper, function()
		if abort then
			app.send("ExitMatch", packet.id, false)
		else
			abort = true
			app.toast("다시 누르면 나가요. 내 영역은 비워져요.")
			task.delay(3, function()
				abort = false
			end)
		end
	end, "home")
	exit.Name = "Leave"
	-- Over the bare page the header pieces need their own backing.
	local floating = not layout.wide and not layout.strip
	local topic = layout.topic
	if floating then
		local pill = UI.box(root, topic.x, topic.y, topic.w, topic.h, UI.paper, 13)
		UI.outline(pill, 2.5)
	end
	local goal = Challenge.goals[packet.challenge]
	local title = UI.text(root, Topics[packet.topicId], topic.x + 2, topic.y, topic.w - 4, topic.h - 16, 22)
	local mission = UI.box(root, topic.x, topic.y + topic.h - 17, topic.w, 18, UI.ink, 8)
	local counter = UI.text(mission, "", 1, 0, topic.w - 2, 18, 13, UI.gold)
	local function progress()
		local count = Challenge.progress(packet.challenge, doc.board.pixels, slot)
		counter.Text = goal.short .. " " .. count .. "/" .. goal.target
		counter.TextColor3 = if count == goal.target then UI.mint else UI.gold
	end
	title.Name = "Topic"
	local timer = UI.box(root, layout.clock.x, layout.clock.y, layout.clock.w, layout.clock.h, UI.ink, 12)
	timer.AnchorPoint = Vector2.new(0.5, 0.5)
	timer.Position += UDim2.fromOffset(layout.clock.w / 2, layout.clock.h / 2)
	local clock = UI.text(timer, "", 2, 0, layout.clock.w - 4, layout.clock.h, 22, UI.white)
	if layout.seat then
		local seat = layout.seat
		local label = UI.text(root, "내 자리는 " .. rect.label, seat.x, seat.y, seat.w, seat.h, 17)
		label.TextXAlignment = Enum.TextXAlignment.Right
	end
	if not doc.zoom then
		UI.minimap(root, layout.map.x, layout.map.y, 42, mode, slot, packet.bots)
	end
	UI.box(root, sheetRect.x + 4, sheetRect.y + 6, sheetRect.w, sheetRect.h, UI.ink).BackgroundTransparency = 0.72
	local window = UI.box(root, sheetRect.x, sheetRect.y, sheetRect.w, sheetRect.h, UI.white)
	window.Name = "PaperWindow"
	window.ClipsDescendants = doc.zoom
	UI.outline(window, 3, UI.ink)
	local sheet = UI.box(window, 0, 0, layout.paperWidth, layout.paperHeight, UI.white)
	sheet.Name = "DrawingPaper"
	local image = Renderer.new(sheet, 64, rect.h, app.settings.fallback)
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
		for _, mark in ipairs(Challenge.marks(slot, rect.h)) do
			local step = layout.paperWidth / 64
			local vertical = mark.x ~= 32
			indicator(
				if vertical then (if mark.x == 0 then 0 else layout.paperWidth - 5) else (mark.x - 5) * step,
				if vertical then (mark.y - 5) * step else (if mark.y == 0 then 0 else layout.paperHeight - 5),
				if vertical then 5 else 10 * step,
				if vertical then 10 * step else 5,
				Color3.fromHex("FF3684")
			)
		end
	end
	local layer = UI.box(sheet, 0, 0, layout.paperWidth, layout.paperHeight, nil)
	layer.Name = "DrawInput"
	layer.ZIndex = 7
	local verticalBar, horizontalBar, navigator, focus
	if doc.zoom then
		-- Reuse the live EditableImage. On fallback devices the frame still shows the viewport.
		navigator = UI.box(root, layout.map.x - 1, layout.map.y - 1, 44, 44, UI.ink, 6)
		navigator.Name = "Navigator"
		navigator.Active = true
		local thumbW = 38 * 64 / rect.h
		local thumb = UI.box(navigator, (44 - thumbW) / 2, 3, thumbW, 38, UI.white)
		if image.native() then
			local preview = image.label:Clone()
			preview.Parent = thumb
		end
		focus =
			UI.box(thumb, 0, 0, thumbW * sheetRect.w / layout.paperWidth, 38 * sheetRect.h / layout.paperHeight, UI.sky)
		focus.BackgroundTransparency = 0.75
		UI.outline(focus, 2, UI.red)
		verticalBar =
			UI.box(root, sheetRect.x + sheetRect.w + 3, 0, 5, sheetRect.h ^ 2 / layout.paperHeight, UI.gold, 3)
		if layout.paperWidth > sheetRect.w then
			horizontalBar =
				UI.box(root, 0, sheetRect.y + sheetRect.h + 2, sheetRect.w ^ 2 / layout.paperWidth, 4, UI.gold, 2)
		end
	end
	local function pan(dx: number, dy: number)
		doc.panX = math.clamp(doc.panX - dx / math.max(1, layout.paperWidth - sheetRect.w), 0, 1)
		doc.panY = math.clamp(doc.panY - dy / math.max(1, layout.paperHeight - sheetRect.h), 0, 1)
		local x, y = Layout.offset(layout, doc.panX, doc.panY)
		sheet.Position = UDim2.fromOffset(x, y)
		if focus then
			focus.Position = UDim2.fromScale(-x / layout.paperWidth, -y / layout.paperHeight)
		end
		if verticalBar then
			verticalBar.Position =
				UDim2.fromOffset(sheetRect.x + sheetRect.w + 3, sheetRect.y - y * sheetRect.h / layout.paperHeight)
		end
		if horizontalBar then
			horizontalBar.Position =
				UDim2.fromOffset(sheetRect.x - x * sheetRect.w / layout.paperWidth, sheetRect.y + sheetRect.h + 2)
		end
	end
	pan(0, 0)
	if navigator then
		local nav = navigator
		nav.InputBegan:Connect(function(input)
			if
				input.UserInputType ~= Enum.UserInputType.Touch
				and input.UserInputType ~= Enum.UserInputType.MouseButton1
			then
				return
			end
			doc.finish()
			local point = input.Position
			local u = (point.X - nav.AbsolutePosition.X - 22) / (38 * 64 / rect.h)
			local v = (point.Y - nav.AbsolutePosition.Y - 22) / 38
			doc.panX = 0.5 + u * layout.paperWidth / math.max(1, layout.paperWidth - sheetRect.w)
			doc.panY = 0.5 + v * layout.paperHeight / math.max(1, layout.paperHeight - sheetRect.h)
			pan(0, 0)
		end)
	end
	local cursor = brushCursor(layer, doc)
	local toolButtons: { [string]: TextButton } = {}
	local paletteButtons: { TextButton } = {}
	local sizes = if packet.rights.fine then { 1, 2, 4, 8 } else { 2, 4, 8 }
	local limit = if packet.rights.paint then #Palette else 24
	local perPage = #layout.swatches
	local pages = math.ceil(limit / perPage)
	doc.page = math.clamp(doc.page, 1, pages)

	local function button(r: any, caption: string, color: Color3, action: () -> (), mark: string?)
		return UI.button(root, caption, r.x, r.y, r.w, r.h, color, action, mark)
	end

	local function selectTool(tool: string)
		if doc.lock then
			return
		end
		doc.finish()
		-- Leaving the hand for the eraser only picks it up again. It must not count towards the double tap.
		local wasMoving = doc.moving
		if tool == "move" then
			doc.moving = not doc.moving
			if doc.moving then
				cursor.hide()
			end
		else
			doc.moving = false
		end
		if tool == "eraser" and doc.tool == "eraser" and not wasMoving then
			if wipe then
				wipe = false
				doc.clear()
				app.toast("전체를 지웠어요. 취소로 되돌릴 수 있어요.")
			else
				wipe = true
				app.toast("한 번 더 누르면 전체를 지워요.")
				task.delay(3, function()
					wipe = false
				end)
			end
			return
		end
		wipe = false
		if tool == "clear" then
			doc.clear()
			app.toast("전체를 지웠어요. 취소로 되돌릴 수 있어요.")
		elseif tool == "undo" or tool == "redo" then
			doc.history(tool)
		elseif tool == "grid" then
			doc.grid = not doc.grid
			grid.Visible = doc.grid
		elseif tool == "diamond" and not packet.rights.paint then
			app.toast("페인트 패스에 포함된 마름모 펜이에요.")
		elseif tool ~= "move" then
			doc.tool = tool
			if tool == "diamond" then
				doc.size = 8
			end
		end
		for name, b in pairs(toolButtons) do
			local on = if doc.moving then name == "move" else doc.tool == name or (name == "grid" and doc.grid)
			b.BackgroundColor3 = if on then UI.gold else UI.paper
			UI.selected(b, on)
		end
	end
	local names = { "펜", "지우개", "채우기", "취소", "다시", "격자", "색 집기", "비우기" }
	local letters = { "B", "E", "G", "Z", "Y", "H", "C", "" }
	for i, tool in ipairs({ "pen", "eraser", "fill", "undo", "redo", "grid", "picker", "clear" }) do
		local r = layout.tools[i]
		if not r then
			break
		end
		local action = if doc.zoom and tool == "grid" then "move" else tool
		local b = button(r, if action == "move" then "이동" else names[i], UI.paper, function()
			selectTool(action)
		end, action)
		if action ~= "move" and Input.KeyboardEnabled and r.w < 72 and letters[i] ~= "" then
			UI.text(b, letters[i], r.w - 15, 2, 12, 12, 10, UI.muted)
		end
		toolButtons[action] = b
	end
	toolButtons.diamond = button(layout.brush, "", UI.paper, function()
		selectTool("diamond")
	end, if packet.rights.paint then "diamond" else "lock")
	for name, b in pairs(toolButtons) do
		local on = if doc.moving then name == "move" else doc.tool == name or (name == "grid" and doc.grid)
		b.BackgroundColor3 = if on then UI.gold else UI.paper
		UI.selected(b, on)
	end

	local function size(delta: number)
		if not doc.lock then
			doc.finish()
			local i = table.find(sizes, doc.size) or 1
			doc.size = sizes[math.clamp(i + delta, 1, #sizes)]
			-- Preview the new width in the middle of the sheet, mostly for touch screens.
			cursor.show(doc.board.height / 2 * 64 + 32, os.clock() + 0.8)
		end
	end
	local minus = button(layout.minus, "", UI.paper, function()
		size(-1)
	end)
	local disconnect = connectInput(layer, doc, cursor, size, pan)
	local plus = button(layout.plus, "", UI.paper, function()
		size(1)
	end)
	-- Bars instead of glyphs, so the signs look the same in every font.
	local function sign(parent: TextButton, r: any, center: number, cross: boolean)
		local long = math.floor(math.clamp(r.h * 0.3, 12, 20))
		UI.box(parent, center - long / 2, r.h / 2 - 4, long, 4, UI.ink, 2)
		if cross then
			UI.box(parent, center - 2, r.h / 2 - 2 - long / 2, 4, long, UI.ink, 2)
		end
	end
	local pillW = math.floor(math.clamp(layout.minus.w * 0.72, 36, 50))
	sign(minus, layout.minus, (layout.minus.w - pillW / 2) / 2 + 1, false)
	sign(plus, layout.plus, layout.plus.w - (layout.plus.w - pillW / 2) / 2 - 1, true)
	local middle = (layout.minus.x + layout.minus.w + layout.plus.x) / 2
	local readout = UI.box(root, middle - pillW / 2, layout.minus.y + layout.minus.h / 2 - 15, pillW, 27, UI.ink, 14)
	readout.ZIndex = 4
	local weight = UI.text(readout, "", 3, 0, pillW - 6, 27, 14, UI.gold)
	local function recolor()
		for i, b in ipairs(paletteButtons) do
			local index = (doc.page - 1) * perPage + i
			b.Visible = index <= limit
			if b.Visible then
				local c = Color3.fromHex(Palette[index])
				b.BackgroundColor3 = c
				UI.selected(b, doc.color == index)
				local tick = b:FindFirstChild("Tick") :: TextLabel
				tick.Visible = doc.color == index
				tick.TextColor3 = if c.G * 0.6 + c.R * 0.3 + c.B * 0.1 < 0.56 then UI.white else UI.ink
			end
		end
	end
	for i, r in ipairs(layout.swatches) do
		local b = button(r, "", UI.paper, function()
			if doc.lock then
				return
			end
			doc.finish()
			doc.color = (doc.page - 1) * perPage + i
			if doc.moving or doc.tool == "eraser" or doc.tool == "picker" then
				selectTool("pen")
			end
			recolor()
		end)
		local tint = b:FindFirstChildOfClass("UIGradient")
		if tint then
			tint:Destroy()
		end
		UI.text(b, "✓", 0, 0, r.w, r.h, 26).Name = "Tick"
		paletteButtons[i] = b
	end
	recolor()
	local pager = button(layout.page, "", UI.paper, function()
		doc.page = doc.page % pages + 1
		recolor()
	end)
	pager.Active = pages > 1
	local chip = if layout.page.w < 80 then 12 else math.min(28, layout.page.h - 16)
	local ink = UI.box(pager, if chip == 12 then 4 else 9, (layout.page.h - chip) / 2 - 2, chip, chip, UI.ink, 8)
	UI.outline(ink, 2)
	local inset = chip + (if chip == 12 then 7 else 14)
	local page = UI.text(pager, "", inset, 0, layout.page.w - inset - 2, layout.page.h - 5, 16)
	local zoom = button(layout.zoomButton, if doc.zoom then "전체" else "확대", UI.sky, function()
		doc.finish()
		doc.zoom = not doc.zoom
		app.zoomByMode[mode] = doc.zoom
		doc.moving = false
		app.render()
		if doc.zoom and not app.zoomHint then
			app.zoomHint = true
			app.toast("이동 도구로 밀거나 오른쪽 위 지도를 눌러요.")
		end
	end, "zoom")
	zoom.Name = "Zoom"
	local done = button(layout.done, "", UI.mint, doc.complete)
	done.Name = "Submit"
	local doneText = UI.text(done, "", 3, 0, layout.done.w - 6, layout.done.h - 5, 20)
	local keys: { [Enum.KeyCode]: () -> () } = {
		[Enum.KeyCode.LeftBracket] = function()
			size(-1)
		end,
		[Enum.KeyCode.RightBracket] = function()
			size(1)
		end,
	}
	for code, tool in pairs({ B = "pen", E = "eraser", G = "fill", Y = "redo", H = "grid", C = "picker" }) do
		keys[(Enum.KeyCode :: any)[code]] = function()
			-- Repeating a key must not count as the double tap that clears the sheet.
			if tool ~= "eraser" or doc.tool ~= "eraser" or doc.moving then
				selectTool(tool)
			end
		end
	end
	keys[Enum.KeyCode.Z] = function()
		local shift = Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)
		selectTool(if shift then "redo" else "undo")
	end
	local typed = Input.InputBegan:Connect(function(input)
		local run = keys[input.KeyCode]
		if run and not Input:GetFocusedTextBox() then
			run()
		end
	end)
	local function cleanup()
		typed:Disconnect()
		disconnect()
	end
	doc.dirty = true
	local total = Config.Draw[mode]
	local lastSecond = -1
	local lastRender = 0
	local warned = false
	local function tick()
		local time, seconds = UI.time(packet.deadline)
		clock.Text = time
		timer.BackgroundColor3 = if seconds <= 10 then UI.red else UI.ink
		local share = math.clamp((packet.deadline - workspace:GetServerTimeNow()) / total, 0, 1)
		bar.Size = UDim2.fromOffset(math.ceil(layout.bar.w * share), layout.bar.h)
		bar.BackgroundColor3 = if seconds <= 10 then UI.coral elseif share < 0.5 then UI.gold else UI.mint
		if seconds ~= lastSecond then
			lastSecond = seconds
			if seconds <= 10 and seconds > 0 then
				Sound.play("hurry", if seconds <= 3 then 1.35 else 1)
				if not app.settings.reduce then
					Effects.pop(timer, 1.16)
				end
			end
		end
		cursor.step()
		if doc.picked then
			doc.picked = false
			doc.page = math.clamp(math.ceil(doc.color / perPage), 1, pages)
			selectTool("pen")
			recolor()
		end
		toolButtons.undo.BackgroundColor3 = if #doc.board.undo > 0 then UI.paper else UI.faint
		toolButtons.redo.BackgroundColor3 = if #doc.board.redo > 0 then UI.paper else UI.faint
		weight.Text = tostring(doc.size) .. "px"
		page.Text = if pages > 1
			then string.format(if layout.page.w < 120 then "%d/%d" else "색 %d/%d ›", doc.page, pages)
			else "지금 색"
		ink.BackgroundColor3 = if doc.tool == "eraser" then UI.white else Color3.fromHex(Palette[doc.color])
		doc.step(os.clock(), packet.deadline - workspace:GetServerTimeNow())
		if doc.dirty and (image.native() or os.clock() - lastRender > 0.05) then
			progress()
			local step = image.write(doc.board.pixels)
			doc.dirty = false
			lastRender = os.clock()
			if step > 1 and not warned then
				warned = true
				app.toast("기기 표시 한도로 축소해 보여요. 원본은 유지돼요.")
			end
		end
		done.BackgroundColor3 = if doc.ready then UI.gold else UI.mint
		if doc.request ~= nil then
			doneText.Text = "동기화 중"
		elseif doc.ready then
			doneText.Text = "완료 취소"
		else
			local others = app.state.readyCount or 0
			doneText.Text = if app.state.missing or packet.bots
				then "결과 보기"
				elseif others > 0 then string.format("완료 · %d/%d", others, app.state.remaining)
				else "완료"
		end
	end
	tick()
	return { tick = tick, cleanup = cleanup }
end

return Drawing
