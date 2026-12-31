--!strict
local T = require(script.Parent.Locale).text
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Ink = require(Shared.Ink)
local P = require(script.Parent.PaintUI)
local UI = require(script.Parent.UI)
local Tools = {}

local tools = {
	{ "pen", T("펜"), "346BEC" },
	{ "marker", T("마커"), "984DDA" },
	{ "eraser", T("지우개"), "E34987" },
	{ "fill", T("채우기"), "DB7900" },
	{ "picker", T("스포이트"), "017B85" },
	{ "line", T("직선"), "4964BF" },
	{ "box", T("도형"), "DD4B5C" },
	{ "move", T("이동"), "088E63" },
	{ "grid", T("격자"), "60628B" },
}
local keymap: { [string]: string } = {
	B = "pen",
	M = "marker",
	E = "eraser",
	G = "fill",
	C = "picker",
	L = "line",
	V = "move",
	H = "grid",
	One = "pen",
	Two = "marker",
	Three = "eraser",
	Four = "fill",
	Five = "picker",
	Six = "line",
	Seven = "box",
	Eight = "move",
	Nine = "grid",
	Z = "undo",
	Y = "redo",
	X = "zoom",
	LeftBracket = "smaller",
	RightBracket = "larger",
}
local shapeNames =
	{ box = T("사각형"), ellipse = T("타원"), star = T("별"), marker = T("마커"), diamond = T("마름모") }

function Tools.mount(root: Frame, app: any, layout: any)
	local doc = app.doc
	local mode = app.state.mode
	local popup: Frame? = nil
	local function close()
		if popup then
			popup:Destroy()
			popup = nil
		end
	end
	local function zoom(move: boolean)
		doc.finish()
		doc.zoom = not doc.zoom
		app.zoomByMode[mode] = doc.zoom
		if move then
			doc.select("move")
		elseif doc.tool == "move" then
			doc.select("pen")
		end
		doc.panelOpen = false
		app.render()
	end
	local function choose(index: number, options: { string })
		close()
		local r = layout.tools[index]
		local width = #options * 65 + 12
		local x = math.clamp(r.x + r.w / 2 - width / 2, 6, app.w - width - 6)
		local y = math.max(6, r.y - 83)
		local overlay = UI.box(root, 0, 0, app.w, app.h, nil)
		overlay.ZIndex = 20
		popup = overlay
		P.hit(overlay, "Dismiss", -100, -100, app.w + 200, app.h + 200, close)
		local card = P.card(overlay, { x = x, y = y, w = width, h = 74 }, "Variants")
		card.Active = true
		for i, option in ipairs(options) do
			local button = P.tile(
				card,
				option,
				{ x = 6 + (i - 1) * 65, y = 6, w = 65, h = 62 },
				option,
				shapeNames[option],
				P.blue,
				function()
					doc.select(option)
					close()
				end
			)
			button.set(doc.tool == option)
		end
	end
	local function action(name: string)
		close()
		if doc.lock then
			return
		end
		doc.finish()
		doc.panelOpen = false
		if name == "clear" then
			local index = doc.board.active
			app.confirm(index .. T("번 레이어의 그림을 지울까요?"), doc.clear)
		elseif name == "undo" or name == "redo" then
			doc.history(name)
		elseif name == "smaller" or name == "larger" then
			doc.resize(doc.size + (if name == "smaller" then -1 else 1))
			doc.previewSize = doc.sizes[doc.tool] ~= nil
		elseif name == "grid" then
			doc.grid = not doc.grid
		elseif name == "zoom" then
			zoom(false)
		elseif name == "move" and not doc.zoom then
			zoom(true)
		elseif name == "move" and doc.tool == "move" then
			doc.select("pen")
		elseif name == "box" then
			choose(7, { "box", "ellipse", "star" })
		elseif name == "marker" and (doc.tool == "marker" or doc.tool == "diamond") then
			choose(2, { "marker", "diamond" })
		else
			doc.select(name)
		end
	end
	local buttons = {}
	for i, entry in ipairs(tools) do
		local name, title, hex = entry[1], entry[2], entry[3]
		local r = layout.tools[i]
		local color = Color3.fromHex(hex)
		local t = P.tile(root, name, r, name, title, color, function()
			action(name)
		end)
		buttons[name] = t
		if r.w >= 56 and r.h >= 52 and Input.KeyboardEnabled then
			UI.text(t.face, tostring(i), 3, 1, 11, 13, 11, P.muted)
		end
		if name == "box" or name == "marker" then
			local a = UI.mark(t.face, "down", t.face.Size.X.Offset - 12, 5, 8, color)
			a.Name = "More"
		end
	end
	for i, name in ipairs({ "undo", "redo", "clear" }) do
		local tint = if name == "clear" then P.rose else UI.ink
		buttons[name] = P.tile(root, name, layout.actions[i], name, nil, tint, function()
			action(name)
		end)
	end
	local zoomButton = P.tile(
		root,
		"Zoom",
		layout.zoomButton,
		nil,
		if doc.zoom then "1×" else "2×",
		P.blue,
		function()
			action("zoom")
		end
	)
	zoomButton.set(doc.zoom)
	local ink
	if layout.open then
		local r = layout.open
		local open = P.tile(root, "Colors", r, nil, nil, P.blue, function()
			doc.finish()
			doc.panelOpen = not doc.panelOpen
		end)
		local d = math.min(r.w, r.h) - 16
		ink = UI.box(open.face, (open.face.Size.X.Offset - d) / 2, (open.face.Size.Y.Offset - d) / 2, d, d, UI.ink, 24)
		UI.outline(ink, 2)
	end
	local typed = Input.InputBegan:Connect(function(input, used)
		if used or Input:GetFocusedTextBox() or app.root:FindFirstChild("Confirmation") then
			return
		end
		local name = keymap[input.KeyCode.Name]
		if name then
			local shift = Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)
			action(if shift and name == "undo" then "redo" else name)
		end
	end)
	local lastTool = ""
	local function update()
		if lastTool ~= doc.tool then
			lastTool = doc.tool
			for _, entry in ipairs(tools) do
				local name = entry[1]
				if name ~= "grid" then
					local tool = doc.tool
					local variant = (name == "box" and (tool == "ellipse" or tool == "star"))
						or (name == "marker" and tool == "diamond")
					local tile = buttons[name]
					tile.set(name == tool or variant)
					if name == "box" or name == "marker" then
						local glyph = tile.glyph
						local symbol = if variant then tool else name
						if glyph.Name ~= symbol then
							tile.glyph = UI.mark(
								tile.face,
								symbol,
								glyph.Position.X.Offset,
								glyph.Position.Y.Offset,
								glyph.Size.X.Offset,
								Color3.fromHex(entry[3])
							)
							glyph:Destroy()
						end
						tile.label.Text = if variant then shapeNames[tool] else entry[2]
					end
				end
			end
		end
		if ink then
			ink.BackgroundColor3 = Color3.fromRGB(Ink.channels(doc.color))
		end
		buttons.grid.set(doc.grid)
		buttons.undo.set(false, #doc.board.undo > 0 and not doc.lock)
		buttons.redo.set(false, #doc.board.redo > 0 and not doc.lock)
		buttons.clear.set(false, doc.board.layers[doc.board.active].visible and not doc.lock)
	end
	return update, function()
		typed:Disconnect()
	end
end
return Tools
