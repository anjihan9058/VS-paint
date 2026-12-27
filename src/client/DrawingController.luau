--!strict
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Math = require(Shared.CanvasMath)
local Layout = require(Shared.DrawingLayout)
local Palette = require(Shared.Palette)
local Topics = require(Shared.Topics)
local UI = require(script.Parent.UI)
local Renderer = require(script.Parent.CanvasRenderer)
local Drawing = {}

local function minimap(parent: Frame, x: number, y: number, mode: number, slot: number)
	local tile = UI.box(parent, x, y, 42, 42, UI.ink, 5)
	local th = if mode == 2 then 38 else 18
	for i = 1, mode do
		local dx = (i - 1) % 2 * 20
		local dy = math.floor((i - 1) / 2) * 20
		local block = UI.box(tile, dx + 2, dy + 2, 18, th, if i == slot then UI.gold else UI.paper, 3)
		UI.text(block, if i == slot then "나" else "?", 1, 0, 16, th, 12)
	end
end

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

local function connectInput(layer: Frame, doc: any): () -> ()
	local pointer: InputObject? = nil
	local function point(input: InputObject)
		local p = input.Position
		local origin, size = layer.AbsolutePosition, layer.AbsoluteSize
		return Math.point(p.X - origin.X, p.Y - origin.Y, size.X, size.Y, doc.board.height, doc.unit)
	end
	local function finish()
		pointer = nil
		doc.finish()
	end
	layer.Active = true
	layer.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if pointer or doc.lock or (t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch) then
			return
		end
		pointer = input
		doc.start(point(input))
	end)
	local move = Input.InputChanged:Connect(function(input)
		local held = pointer
		if not held then
			return
		end
		if
			held == input
			or (
				held.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement
			)
		then
			doc.drag(point(input))
		end
	end)
	local release = Input.InputEnded:Connect(function(input)
		local held = pointer
		if
			held
			and (
				held == input
				or (
					held.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseButton1
				)
			)
		then
			if input.UserInputState ~= Enum.UserInputState.Cancel then
				doc.drag(point(input))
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
	local layout = Layout.compute(w, h, mode)
	local rect = Math.region(mode, slot)
	local sheetRect = layout.sheet
	local bg = app.tint("paper", Color3.fromHex("F4EBD8"))
	local root = UI.box(app.root, 0, 0, w, h, bg)
	root.Active = true
	UI.box(root, 0, 0, w, 49, UI.paper)
	UI.box(root, 0, 49, w, 2, UI.ink)
	local abort = false
	local exit = UI.button(root, "", 4, 2, 44, 44, UI.paper, function()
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
	UI.text(root, Topics[packet.topicId], 56, 4, w / 2 - 100, 40, 22, nil, true)
	local timer = UI.box(root, (w - 78) / 2, 5, 78, 38, UI.ink, 12)
	local clock = UI.text(timer, "", 2, 0, 74, 38, 22, UI.white)
	UI.text(root, rect.label, w / 2 + 44, 5, w / 2 - 96, 38, 16)
	minimap(root, w - 48, 3, mode, slot)
	local sheet = UI.box(root, sheetRect.x, sheetRect.y, sheetRect.w, sheetRect.h, UI.white)
	UI.outline(sheet, 2, UI.ink)
	local image = Renderer.new(sheet, 64, rect.h, app.settings.fallback)
	local grid = guides(sheet, sheetRect, mode, slot)
	grid.Visible = doc.grid
	local layer = UI.box(sheet, 0, 0, sheetRect.w, sheetRect.h, nil)
	layer.ZIndex = 7
	local cleanup = connectInput(layer, doc)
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
		if tool == "undo" or tool == "redo" then
			doc.history(tool)
		elseif tool == "grid" then
			doc.grid = not doc.grid
			grid.Visible = doc.grid
		elseif tool == "diamond" and not packet.rights.paint then
			app.toast("페인트 패스에 포함된 마름모 펜이에요.")
		else
			doc.tool = tool
			if tool == "diamond" then
				doc.size = 8
			end
		end
		for name, b in pairs(toolButtons) do
			local on = doc.tool == name or (name == "grid" and doc.grid)
			b.BackgroundColor3 = if on then UI.gold else UI.paper
			UI.selected(b, on)
		end
	end
	for i, tool in ipairs({ "pen", "eraser", "fill", "undo", "redo", "grid" }) do
		local text = ({ "펜", "지우개", "채우기", "취소", "다시", "격자" })[i]
		toolButtons[tool] = button(layout.tools[i], text, UI.paper, function()
			selectTool(tool)
		end, tool)
	end
	toolButtons.diamond = button(layout.brush, "", UI.paper, function()
		selectTool("diamond")
	end, if packet.rights.paint then "diamond" else "lock")
	for name, b in pairs(toolButtons) do
		local on = doc.tool == name or (name == "grid" and doc.grid)
		b.BackgroundColor3 = if on then UI.gold else UI.paper
		UI.selected(b, on)
	end

	local function size(delta: number)
		if not doc.lock then
			doc.finish()
			local i = table.find(sizes, doc.size) or 1
			doc.size = sizes[math.clamp(i + delta, 1, #sizes)]
		end
	end
	local minus = button(layout.minus, "", UI.paper, function()
		size(-1)
	end)
	local weight = UI.text(minus, "", 2, 0, layout.minus.w - 4, layout.minus.h, 15)
	button(layout.plus, "＋", UI.paper, function()
		size(1)
	end)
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
			if doc.tool == "eraser" then
				selectTool("pen")
			end
			recolor()
		end)
		UI.text(b, "✓", 0, 0, r.w, r.h, 23).Name = "Tick"
		paletteButtons[i] = b
	end
	recolor()
	local pager = button(layout.page, "", UI.paper, function()
		doc.page = doc.page % pages + 1
		recolor()
	end)
	local page = UI.text(pager, "", 3, 0, layout.page.w - 6, layout.page.h, 15)
	local done = button(layout.done, "", UI.mint, doc.complete)
	local doneText = UI.text(done, "", 3, 0, layout.done.w - 6, layout.done.h, 17)
	doc.dirty = true
	local lastRender = 0
	local warned = false
	local function tick()
		local time, seconds = UI.time(packet.deadline)
		clock.Text = time
		timer.BackgroundColor3 = if seconds <= 10 then UI.red else UI.ink
		weight.Text = "− " .. tostring(doc.size) .. "px"
		page.Text = if pages > 1 then string.format("색 %d/%d ›", doc.page, pages) else "색상"
		doc.step(os.clock(), packet.deadline - workspace:GetServerTimeNow())
		if doc.dirty and (image.native() or os.clock() - lastRender > 0.05) then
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
			doneText.Text = if app.state.missing then "결과 보기" else "완료"
		end
	end
	tick()
	return { tick = tick, cleanup = cleanup }
end

return Drawing
