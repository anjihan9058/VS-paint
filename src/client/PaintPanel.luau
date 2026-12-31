--!strict
local T = require(script.Parent.Locale).text
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Ink = require(Shared.Ink)
local UI = require(script.Parent.UI)
local P = require(script.Parent.PaintUI)
local Wheel = require(script.Parent.ColorWheel)
local Renderer = require(script.Parent.CanvasRenderer)
local Panel = {}

local function asColor(rgb: number): Color3
	return Color3.fromRGB(Ink.channels(rgb))
end

local function slider(
	parent: Frame,
	name: string,
	title: string,
	y: number,
	h: number,
	tint: Color3,
	bind: any,
	onChange: (number) -> ()
)
	local w = parent.Size.X.Offset
	local area = UI.box(parent, 0, y, w, h, nil)
	area.Name = name
	local half = math.floor(h * 0.48)
	local label = UI.text(area, title, 5, 0, w - 58, half, math.min(15, half - 2), UI.ink, true)
	local value = UI.text(area, "", w - 57, 0, 52, half, math.min(15, half - 2), tint)
	value.TextXAlignment = Enum.TextXAlignment.Right
	local width = w - 22
	local track = UI.box(area, 11, half + (h - half) / 2 - 3, width, 6, P.edge, 4)
	local fill = UI.box(track, 0, 0, 1, 6, tint, 4)
	local knob = UI.box(track, 0, 3, 14, 14, UI.white, 7)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.outline(knob, 2, tint)
	local enabled = true
	bind(area, function(p: Vector3)
		if enabled then
			onChange(math.clamp((p.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1))
		end
	end)
	return function(fraction: number, caption: string, active: boolean, special: string?)
		enabled = active
		fill.Visible = active
		knob.Visible = active
		fill.Size = UDim2.fromScale(fraction, 1)
		knob.Position = UDim2.fromScale(fraction, 0.5)
		value.Text = if active then caption else "–"
		label.Text = special or title
		label.TextColor3 = if active then UI.ink else P.muted
		value.TextColor3 = if active then tint else P.muted
	end
end

local function swatch(parent: Frame, name: string, x: number, y: number, w: number, h: number, doc: any): any
	local current: number? = nil
	local hit = P.hit(parent, name, x, y, w, h, function()
		if current then
			doc.setColor(current)
		end
	end)
	local d = math.max(10, math.min(w, h) - 6)
	local dot = UI.box(hit, (w - d) / 2, (h - d) / 2, d, d, P.pale, math.floor(d * 0.36))
	local stroke = UI.outline(dot, 1, P.edge)
	local size = math.floor(d * 0.43)
	local check: Frame? = nil
	local selected: boolean? = nil
	return function(rgb: number?)
		local on = rgb == doc.color
		if current == rgb and selected == on then
			return
		end
		selected = on
		current = rgb
		hit.Visible = rgb ~= nil
		local c = if rgb then asColor(rgb) else P.pale
		local bright = (c.R * 0.299 + c.G * 0.587 + c.B * 0.114) > 0.62
		dot.BackgroundColor3 = c
		if check then
			check:Destroy()
			check = nil
		end
		if on then
			check = UI.mark(dot, "done", (d - size) / 2, (d - size) / 2, size, if bright then UI.ink else UI.white)
		end
		stroke.Color = if on then UI.ink elseif rgb then c:Lerp(UI.ink, 0.14) else P.edge
		stroke.Thickness = if on then 2.5 else 1
	end
end

local basic = { 2, 1, 4, 18, 8, 10, 11, 16, 14, 20, 23, 27, 21, 9, 15, 19, 13, 7 }
local extra = { 3, 5, 6, 30, 26, 24, 28, 12, 17, 35, 34, 32, 31, 25, 33, 22, 36, 29 }
local function palette(root: Frame, doc: any)
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	local tab = math.clamp(math.floor(h * 0.2), 25, 38)
	-- Each of the 36 presets appears once per tone, even on the last page.
	local cols = if h < 108 then 3 elseif w >= 188 then 6 else 4
	local rows = if cols == 6 and h >= 250 then 6 elseif h < 108 then 2 else 3
	local perPage = cols * rows
	local pages = math.ceil(#Ink.palette / perPage)
	local pitch = w / cols
	local line = (h - tab - 3) / rows
	local buttons = {}
	local colors = {}
	for _, list in ipairs({ basic, extra }) do
		for _, id in ipairs(list) do
			table.insert(colors, Ink.palette[id])
		end
	end
	for i = 1, perPage do
		buttons[i] = swatch(
			root,
			"Swatch" .. i,
			math.floor((i - 1) % cols * pitch),
			math.floor((i - 1) / cols) * line,
			math.floor(pitch),
			math.floor(line),
			doc
		)
	end
	local pickers = {}
	for i, name in ipairs({ T("기본"), T("파스텔"), T("진한색") }) do
		local area = { x = (i - 1) * w / 3, y = h - tab, w = math.floor(w / 3), h = tab }
		pickers[i] = P.tile(root, "Tone" .. i, area, nil, name, P.blue, function()
			doc.tone = i
			doc.page = 1
		end)
	end
	local function refresh()
		local tone = doc.tone or 1
		for i, b in ipairs(pickers) do
			b.set(tone == i)
		end
		doc.page = math.clamp(doc.page, 1, pages)
		for i, update in ipairs(buttons) do
			local index = (doc.page - 1) * perPage + i
			local rgb = colors[index]
			if tone > 1 and rgb ~= Ink.white and rgb ~= Ink.palette[2] then
				local c = asColor(rgb):Lerp(if tone == 2 then UI.white else UI.ink, if tone == 2 then 0.5 else 0.35)
				rgb = Ink.rgb(math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
			end
			update(rgb)
		end
	end
	return refresh, pages
end

local function thumbnail(frame: Frame, app: any)
	-- Small checkerboard preview of this layer alone, independent of visibility.
	local image = nil
	local sample = buffer.create(32 * 32 * 4)
	local last = nil
	return function(data: buffer)
		if data == last then
			return
		end
		last = data
		if not image then
			image = Renderer.new(frame, 32, 32, app.settings.fallback)
		end
		for y = 0, 31 do
			for x = 0, 31 do
				local bg = if (math.floor(x / 4) + math.floor(y / 4)) % 2 == 0 then 0xFFF5F2F0 else 0xFFFFFFFF
				local color = buffer.readu32(data, ((y * 4 + 2) * 128 + x * 4 + 2) * 4)
				buffer.writeu32(sample, (y * 32 + x) * 4, Ink.over(bg, color))
			end
		end
		image.write(sample)
	end
end

local function layers(root: Frame, app: any)
	local doc = app.doc
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	local line = math.floor(h / 4)
	local rows = {}
	for index = 1, Ink.maxLayers do
		local y = (Ink.maxLayers - index) * line
		local eye = math.min(44, math.floor(w * 0.3))
		local row = P.tile(
			root,
			"Layer" .. index,
			{ x = 0, y = y, w = w - eye, h = line },
			nil,
			T("레이어 ") .. index,
			P.blue,
			function()
				doc.layer("select", index)
			end
		)
		local visibility = P.tile(
			root,
			"Toggle" .. index,
			{ x = w - eye, y = y, w = eye, h = line },
			"eye",
			nil,
			P.blue,
			function()
				doc.layer("toggle", index)
			end
		)
		local strike = UI.box(
			visibility.face,
			3,
			(visibility.face.Size.Y.Offset - 2) / 2,
			visibility.face.Size.X.Offset - 6,
			3,
			P.rose,
			2
		)
		strike.Rotation = -42
		local d = math.min(line - 16, math.floor(w * 0.2))
		local thumb = UI.box(row.face, 5, (row.face.Size.Y.Offset - d) / 2, d, d, UI.white)
		UI.outline(thumb, 1, P.edge)
		UI.place(row.label, d + 9, 0, row.face.Size.X.Offset - d - 12, row.face.Size.Y.Offset)
		rows[index] = { row = row, visibility = visibility, strike = strike, refresh = thumbnail(thumb, app) }
	end
	local add = P.tile(
		root,
		"AddLayer",
		{ x = 0, y = 0, w = w, h = line },
		nil,
		T("+  레이어 추가"),
		P.blue,
		function()
			doc.layer("add", doc.board.active)
		end
	)
	local ops = {}
	for i, op in ipairs({ "down", "up", "copy", "remove" }) do
		local rect = { x = (i - 1) * w / 4, y = line * 3, w = math.floor(w / 4), h = h - line * 3 }
		ops[op] = P.tile(
			root,
			op,
			rect,
			if op == "remove" then "clear" else op,
			({ T("아래"), T("위"), T("복제"), T("삭제") })[i],
			if op == "remove" then P.rose else UI.ink,
			function()
				local index = doc.board.active
				if op == "remove" then
					app.confirm(index .. T("번 레이어를 삭제할까요?"), function()
						doc.layer(op, index)
					end)
				else
					doc.layer(op, index)
				end
			end
		)
	end
	return function()
		local board = doc.board
		local n = #board.layers
		for i, parts in ipairs(rows) do
			local layer = board.layers[i]
			parts.row.button.Visible = layer ~= nil
			parts.visibility.button.Visible = layer ~= nil
			if layer then
				parts.row.set(i == board.active)
				if not board.brush then
					parts.refresh(layer.pixels)
				end
				parts.strike.Visible = not layer.visible
				local short = parts.row.label.Size.X.Offset < 70
				parts.row.label.Text = if not layer.visible
					then i .. T(" 숨김")
					elseif short then i .. T("번")
					else T("레이어 ") .. i
			end
		end
		add.button.Visible = n < Ink.maxLayers
		add.button.Position = UDim2.fromOffset(0, (Ink.maxLayers - n - 1) * line)
		add.set(true)
		ops.down.set(false, board.active > 1)
		ops.up.set(false, board.active < n)
		ops.copy.set(false, n < Ink.maxLayers)
		ops.remove.set(false, n > 1)
	end
end

function Panel.mount(parent: Frame, app: any, layout: any, bind: any)
	local doc = app.doc
	local r = layout.panel
	local panel = P.card(parent, r, "ColorPanel")
	panel.Active = true
	panel.ZIndex = 12
	local pad = if r.w >= 210 then 10 else 6
	local w, h = r.w - pad * 2, r.h - pad * 2
	local body = UI.box(panel, pad, pad, w, h, nil)
	local tabH = math.clamp(math.floor(h * 0.12), 29, 44)
	local line = math.clamp(math.floor(h * 0.145), 32, 54)
	local ribbonH = math.clamp(math.floor(h * 0.125), 26, 44)
	local tabs = {}
	for i, key in ipairs({ "palette", "wheel", "layers" }) do
		local names = { T("팔레트"), T("색상환"), T("레이어") }
		tabs[key] = P.tile(
			body,
			key,
			{ x = (i - 1) * w / 3, y = 0, w = math.floor(w / 3), h = tabH },
			nil,
			names[i],
			P.blue,
			function()
				doc.tab = key
			end
		)
	end
	local ribbon = UI.box(body, 0, tabH + 2, w, ribbonH, nil)
	local d = ribbonH - 7
	local ink = UI.box(ribbon, 4, 3, d, d, UI.ink, math.floor(d / 2))
	ink.Name = "CurrentInk"
	P.hit(ribbon, "SwitchColor", 0, 0, d + 7, ribbonH, function()
		doc.tab = if doc.tab == "wheel" then "palette" else "wheel"
	end)
	UI.outline(ink, 1.5, UI.ink)
	local pageW = math.clamp(math.floor(w * 0.3), 42, 54)
	local pager = P.tile(
		ribbon,
		"MoreColors",
		{ x = w - pageW, y = 0, w = pageW, h = ribbonH },
		nil,
		"",
		P.blue,
		function()
			doc.page += 1
		end
	)
	local code = UI.text(ribbon, "", d + 8, 0, w - d - 12, ribbonH, math.min(16, w / 10), UI.ink)
	code.TextXAlignment = Enum.TextXAlignment.Left
	local recent = {}
	local span = w - pageW - d - 10
	local count = math.clamp(math.floor(span / 24), 2, 6)
	local quick = UI.box(ribbon, 0, 0, w - pageW, ribbonH, nil)
	for i = 1, count do
		recent[i] =
			swatch(quick, "Recent" .. i, d + 8 + (i - 1) * span / count, 0, math.floor(span / count), ribbonH, doc)
	end
	local recentHint = UI.text(quick, T("최근 색"), d + 7, 0, span, ribbonH, 13, UI.muted)
	local top = tabH + ribbonH + 4
	local space = h - line * 2 - top - 6
	local function section(name: string)
		local area = UI.box(body, 0, top, w, space, nil)
		area.Name = name
		return area
	end
	local presets, mix, stack = section("Presets"), section("Mix"), section("Layers")
	local refreshPalette, pages = palette(presets, doc)
	local refreshWheel = nil
	stack.Size = UDim2.fromOffset(w, h - top)
	local refreshLayers = layers(stack, app)
	local sliders = UI.box(body, 0, 0, w, h, nil)
	UI.box(sliders, 4, h - line * 2 - 3, w - 8, 1, P.edge)
	local width = slider(sliders, "Size", T("굵기"), h - line * 2, line, P.blue, bind, function(fraction)
		doc.resize(fraction * (Ink.maxSize - 1) + 1)
		doc.previewSize = true
	end)
	local alpha = slider(sliders, "Alpha", T("불투명도"), h - line, line, P.rose, bind, function(fraction)
		if not doc.lock then
			doc.alpha = math.max(1, math.round(fraction * 255))
		end
	end)
	local old = ""
	return function()
		panel.Visible = layout.wide or doc.panelOpen == true
		if not panel.Visible then
			return
		end
		local state = table.concat({
			doc.tool,
			doc.tab,
			doc.tone or 1,
			doc.page,
			doc.size,
			doc.color,
			doc.alpha,
			if doc.tab == "layers" then doc.revision else 0,
			doc.recent[1] or -1,
		}, ":")
		if old == state then
			return
		end
		old = state
		for key, tile in pairs(tabs) do
			tile.set(doc.tab == key)
		end
		presets.Visible = doc.tab == "palette"
		stack.Visible = doc.tab == "layers"
		mix.Visible = doc.tab == "wheel"
		sliders.Visible = not stack.Visible
		pager.button.Visible = presets.Visible and pages > 1
		code.Visible = mix.Visible
		quick.Visible = not mix.Visible
		ink.BackgroundColor3 = asColor(doc.color)
		code.Text = "#" .. ink.BackgroundColor3:ToHex():upper()
		for i, update in ipairs(recent) do
			update(doc.recent[i])
		end
		recentHint.Visible = #doc.recent == 0
		if presets.Visible then
			if doc.page > pages then
				doc.page = 1
			end
			pager.label.Text = string.format("%d/%d›", doc.page, pages)
			refreshPalette()
		elseif stack.Visible then
			refreshLayers()
		else
			if not refreshWheel then
				refreshWheel = Wheel.mount(mix, doc, app.settings.fallback, bind)
			end
			refreshWheel()
		end
		local erasing = doc.tool == "eraser"
		width(
			(doc.size - 1) / (Ink.maxSize - 1),
			doc.size .. " px",
			doc.sizes[doc.tool] ~= nil,
			if erasing then T("지우개") else nil
		)
		alpha(
			doc.alpha / 255,
			math.max(1, math.round(doc.alpha * 100 / 255)) .. "%",
			not erasing and doc.tool ~= "picker" and doc.tool ~= "move"
		)
	end
end
return Panel
