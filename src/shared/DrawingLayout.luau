--!strict
-- Pixel-valued safe-area geometry. The document stays in logical coordinates on rotation.
-- y = 0 is the lower edge of the Roblox top bar. `free` is the stretch of that bar without system
-- buttons. The sheet (wide screens) or the header (tall screens) rises into it, so the paper is as
-- large as the screen allows.
local Layout = {}

export type Free = { left: number, right: number, height: number }

local function rect(x: number, y: number, width: number, height: number)
	return { x = math.round(x), y = math.round(y), w = math.floor(width), h = math.floor(height) }
end

local function wide(r: any, w: number, h: number, ratio: number, free: Free?)
	local trays = w >= 950 and h >= 350
	local edge = if trays then 19 else 6
	local side = if trays then 22 else 8
	local gutter = if trays then 22 else 15
	local head = 54
	local room = h - edge * 2 - head
	-- The picker and clear buttons need a fourth row, so very short screens keep the six core tools.
	local columns = if h >= 272 then 2 else 3
	local toolCount = if h >= 318 then 8 else 6
	local rowCount = toolCount / columns
	local cols = if trays then 6 else math.clamp(math.floor(w / 188), 3, 5)
	local pitch = math.clamp(math.floor(room / (rowCount + 1)), 48, if w >= 800 then 78 else 52)
	local swatch = if trays then math.clamp(math.floor((room - 98) / 4), 48, 58) else 48
	local lift = if free then free.height else 0
	local goal = math.floor((h + lift - 10) / ratio)
	local function span(): number
		return w - side * 2 - pitch * columns - swatch * cols - gutter * 2
	end
	-- The trays give up width before the paper does.
	while span() < goal and (pitch > 48 or swatch > 48) do
		pitch = math.max(48, pitch - 2)
		swatch = math.max(48, swatch - 1)
	end
	while span() < goal and cols > 3 do
		cols -= 1
	end
	r.trays = trays
	local gap = if pitch >= 56 then 9 else 4
	local swatchGap = if swatch > 50 then 6 else 4
	local leftWidth = pitch * columns - gap
	local rightWidth = swatch * cols - swatchGap
	local rows = math.clamp(math.floor((room - 98) / swatch), 1, math.ceil(24 / cols))
	-- Very wide windows keep the trays beside the paper instead of at the far edges.
	local group = leftWidth + rightWidth + gutter * 2 + math.min(if r.zoom then 2 * goal else goal, span())
	local leftX = math.max(side, math.floor((w - group) / 2))
	local rightX = w - leftX - rightWidth

	local leftY = math.max(edge, math.floor((h - head - pitch * (rowCount + 1) + gap) / 2))
	r.home = rect(leftX, leftY, 44, 44)
	r.topic = rect(leftX + 50, leftY, leftWidth - 50, 44)
	for i = 0, toolCount - 1 do
		local x = leftX + i % columns * pitch
		local y = leftY + head + math.floor(i / columns) * pitch
		table.insert(r.tools, rect(x, y, pitch - gap, pitch - gap))
	end
	local sizeY = leftY + head + rowCount * pitch
	local half = (leftWidth + gap) / 2
	r.minus = rect(leftX, sizeY, half - gap, pitch - gap)
	r.plus = rect(leftX + half, sizeY, half - gap, pitch - gap)

	local rightY = math.max(edge, math.floor((h - head - rows * swatch - 98) / 2))
	r.clock = rect(rightX, rightY + 2, 78, 38)
	r.map = rect(rightX + rightWidth - 42, rightY, 42, 42)
	if rightWidth >= 200 then
		r.seat = rect(rightX + 84, rightY + 2, rightWidth - 134, 38)
	end
	r.bar = rect(rightX, rightY + 45, rightWidth, 5)
	for i = 0, cols * rows - 1 do
		local x = rightX + i % cols * swatch
		local y = rightY + head + math.floor(i / cols) * swatch
		table.insert(r.swatches, rect(x, y, swatch - swatchGap, swatch - swatchGap))
	end
	local y = rightY + head + rows * swatch
	r.page = rect(rightX, y, rightWidth - 52, 44)
	r.brush = rect(rightX + rightWidth - 45, y, 45, 44)
	r.zoomButton = rect(rightX, y + 51, 45, 47)
	r.done = rect(rightX + 52, y + 51, rightWidth - 52, 47)

	local a, b = leftX + leftWidth + gutter, rightX - gutter
	local top, u = 5, math.floor(math.min(b - a, (h - 10) / ratio))
	if free then
		local from, to = math.max(a, free.left + 10), math.min(b, free.right - 10)
		local raised = math.floor(math.min(to - from, (h + lift - 10) / ratio))
		if raised > u then
			a, b, u, top = from, to, raised, 5 - lift
		end
	end
	local width = if r.zoom then math.min(b - a, 2 * u) else u
	r.sheet = rect((a + b - width) / 2, top + (h - 5 - top - u * ratio) / 2, width, u * ratio)
	r.paperWidth = if r.zoom then 2 * u else u
end

local function tall(r: any, w: number, h: number, ratio: number, free: Free?)
	local span = math.min(620, w - 12)
	local x = (w - span) / 2
	local cols = math.max(6, math.floor(span / 49))
	local raised = free ~= nil and free.height >= 44 and math.min(free.right, w) - free.left >= 258
	local top = if raised then 4 else 58
	-- A square sheet leaves height over on tall phones. More colour rows use it.
	local rows = if h >= 495 and ratio == 1 then 2 else 1
	while ratio == 1 and rows < math.ceil(24 / cols) and h - 129 - (rows + 1) * 48 - top - w >= 0 do
		rows += 1
	end
	local bottomY = h - 49
	local swatchY = bottomY - rows * 48 - 2
	local toolY = swatchY - 50
	local toolCount = math.clamp(math.floor(span / 49), 6, 8)
	for i = 0, toolCount - 1 do
		table.insert(r.tools, rect(x + i * span / toolCount, toolY, span / toolCount - 5, 46))
	end
	local sw = span / cols
	for i = 0, cols * rows - 1 do
		table.insert(r.swatches, rect(x + i % cols * sw, swatchY + math.floor(i / cols) * 48, sw - 5, 44))
	end
	local pitch = math.min(65, math.floor(span * 0.16))
	r.minus = rect(x, bottomY, pitch - 5, 44)
	r.plus = rect(x + pitch, bottomY, pitch - 5, 44)
	r.brush = rect(x + pitch * 2, bottomY, pitch - 5, 44)
	r.zoomButton = rect(x + pitch * 3, bottomY, pitch - 5, 44)
	local remaining = span - pitch * 4
	local pager = math.max(49, math.floor(remaining * 0.42))
	r.page = rect(x + pitch * 4, bottomY, pager - 5, 44)
	r.done = rect(x + pitch * 4 + pager, bottomY, remaining - pager - 5, 44)

	-- The header sits in the top bar when there is room for it.
	local left, right, y = 4, w - 6, 2
	if raised and free then
		left, right = free.left + 4, math.min(free.right, w) - 6
		y = -math.floor(free.height / 2) - 22
		r.bar = rect(0, 0, w, 4)
	else
		r.strip = true
		r.bar = rect(0, 50, w, 3)
	end
	r.home = rect(left, y, 44, 44)
	r.map = rect(right - 42, y + 1, 42, 42)
	r.clock = rect(right - 118, y + 3, 70, 38)
	r.topic = rect(left + 50, y + 2, right - 174 - left, 40)

	local roomH = math.max(4, toolY - 16 - top - 5)
	local u = math.floor(math.min(w - 12, roomH / ratio))
	r.paperWidth = if r.zoom then 2 * u else u
	local width = math.min(w - 12, r.paperWidth)
	r.sheet = rect((w - width) / 2, top + 5 + (roomH - u * ratio) / 2, width, u * ratio)
end

function Layout.compute(w: number, h: number, mode: number, free: Free?, zoom: boolean?): any
	local r: any = { zoom = zoom, wide = w >= 520 and w > h * 1.17, tools = {}, swatches = {} }
	local build = if r.wide then wide else tall
	build(r, w, h, if mode == 2 then 2 else 1, free)
	r.paperHeight = r.paperWidth * (if mode == 2 then 2 else 1)
	return r
end

-- A normalized pan survives resizing. Negative offsets move the sheet beneath its window.
function Layout.offset(layout: any, x: number, y: number): (number, number)
	return -math.round(math.clamp(x, 0, 1) * (layout.paperWidth - layout.sheet.w)),
		-math.round(math.clamp(y, 0, 1) * (layout.paperHeight - layout.sheet.h))
end

return table.freeze(Layout)
