--!strict
-- Coordinates start just below the Roblox bar. Only use negative y positions
-- inside its verified free area. All tools live outside the paper.
local Layout = {}
export type Free = { left: number, right: number, height: number }

local function rect(x: number, y: number, w: number, h: number)
	return { x = math.floor(x), y = math.floor(y), w = math.max(1, math.floor(w)), h = math.max(1, math.floor(h)) }
end

local function landscape(r: any, w: number, h: number, free: Free?)
	local margin = if w >= 1100 and w - h >= 530 then 14 else 6
	local gap = if w >= 1100 and w - h >= 530 then 18 else 10
	local minSide = if w >= 640 then 146 else 134
	local space = 2 * (margin + gap)
	local width = math.max(1, w - 2 * minSide - space)
	local side = math.min(h - 8, width)
	local top = 0
	local x = (w - side) / 2
	if free then
		local first = math.max(minSide + margin + gap, math.ceil(free.left) + 5)
		local last = math.min(w - minSide - margin - gap, math.floor(free.right) - 5)
		local raised = math.min(h + free.height - 8, last - first)
		if raised > side then
			side = raised
			top = -free.height
			x = math.clamp((w - side) / 2, first, last - side)
		end
	end
	local maxSide = math.clamp(math.floor(side * 0.56), 176, 268)
	r.sheet = rect(x, top + (h - top - side) / 2, side, side)
	local left = math.min(maxSide, r.sheet.x - margin - gap)
	local right = math.min(maxSide, w - r.sheet.x - r.sheet.w - margin - gap)
	local leftH = math.min(h - 12, math.max(424, math.floor(left * 2.08)), 542)
	r.panel = rect(r.sheet.x - gap - left, (h - leftH) / 2, left, leftH)
	local rightX = r.sheet.x + r.sheet.w + gap
	local lift = if free and rightX >= free.left + 2 and rightX + right <= free.right then free.height else 0
	local rightH = math.min(h + lift - 12, math.max(424, math.floor(right * 2.1)), 562)
	local rightY = math.floor((h - lift - rightH) / 2)
	r.dock = rect(rightX, rightY, right, rightH)
	local pad = if right >= 200 then 10 else 5
	local inner = right - 2 * pad
	local start = rightX + pad
	local row = math.floor((rightH - pad * 2) / 7)
	r.compact = rightH < 295
	local head = if r.compact then 46 else math.clamp(row, 32, 54)
	local y = rightY + pad
	local badge = if r.compact then 34 else math.min(head, math.max(32, math.floor(inner * 0.32)))
	r.home = rect(start, y, badge, head)
	r.map = rect(start + inner - badge, y, badge, head)
	if r.compact then
		r.clock = rect(start + badge + 2, y, inner - badge * 2 - 4, 22)
		r.topic = rect(start + badge + 2, y + 22, inner - badge * 2 - 4, 20)
		y += head + 1
	else
		r.clock = rect(start + badge + 2, y, inner - badge * 2 - 4, head)
		y += head
		local title = math.clamp(math.floor(row * 1.06), 30, 66)
		r.topic = rect(start, y, inner, title)
		y += title + 6
	end
	local bottom = rightY + rightH - pad
	local footer = math.clamp(row, 32, 56)
	local pitch = (bottom - footer - y - (if r.compact then 2 else 4)) / 4
	local cell = inner / 3
	for i = 0, 11 do
		local area = rect(start + i % 3 * cell, y + math.floor(i / 3) * pitch, cell, pitch)
		if i < 3 then
			table.insert(r.actions, area)
		else
			table.insert(r.tools, area)
		end
	end
	local zoom = math.floor(inner / 3)
	r.zoomButton = rect(start, bottom - footer, zoom, footer)
	r.done = rect(start + zoom + 4, bottom - footer, inner - zoom - 4, footer)
end

local function portrait(r: any, w: number, h: number, free: Free?)
	local start, stop, y = 5, w - 5, 4
	local top = 60
	if free and free.height >= 52 and free.right - free.left >= 310 then
		start, stop, y = free.left + 4, free.right - 4, math.floor(-free.height / 2) - 22
		top = 6
	end
	local width = math.min(610, stop - start)
	local x = (start + stop - width) / 2
	r.header = rect(x, y, width, 46)
	r.home = rect(x, y, 44, 46)
	r.topic = rect(x + 44, y, width - 164, 46)
	r.clock = rect(x + width - 118, y, 70, 46)
	r.map = rect(x + width - 46, y, 46, 46)
	local span = math.min(616, w - 12)
	local height = math.min(56, math.floor(h * 0.092))
	local base = h - 2 * height - 16
	local left = (w - span) / 2
	r.dock = rect(left, base, span, 2 * height + 10)
	local pitch = (span - 8) / 9
	for i = 0, 8 do
		table.insert(r.tools, rect(left + 4 + i * pitch, base + 4, pitch, height))
	end
	local key = math.floor((span - 8) / 6.5)
	local row = base + height + 6
	r.open = rect(left + 4, row, key, height)
	for i = 1, 3 do
		table.insert(r.actions, rect(left + 4 + key * i, row, key, height))
	end
	r.zoomButton = rect(left + 4 + key * 4, row, key, height)
	r.done = rect(left + 4 + key * 5, row, span - 8 - 5 * key, height)
	local side = math.min(w - 12, base - top - 10)
	r.sheet = rect((w - side) / 2, top + (base - top - side - 10) / 2, side, side)
	local ph = math.min(464, base - top - 8)
	r.panel = rect(left, base - 7 - ph, math.min(w - 16, 242), ph)
end

function Layout.compute(w: number, h: number, _mode: number, free: Free?, zoom: boolean?): any
	local r: any = { wide = w >= 520 and w > h * 1.15, tools = {}, actions = {}, zoom = zoom }
	local build = if r.wide then landscape else portrait
	build(r, w, h, free)
	r.paperWidth = r.sheet.w * (if zoom then 2 else 1)
	r.paperHeight = r.paperWidth
	return r
end

-- Reuse the same full-resolution result image. Reserve space outside it for
-- the close button and the live timer, even when the top bar is unavailable.
function Layout.view(w: number, h: number, aspect: number, free: Free?)
	local r: any = {}
	local left, right, top = 6, w - 6, 54
	if free and free.height >= 50 and free.right - free.left >= 126 then
		left, right = math.ceil(free.left) + 5, math.floor(free.right) - 5
		top = 0
	end
	local y = if top == 0 and free then -free.height + 3 else 4
	r.close = rect(right - 44, y, 44, 44)
	r.timer = rect(right - 114, y, 66, 44)
	local width = math.min(w - 16, (h - top - 16) * aspect)
	local x = (w - width) / 2
	if free and top == 0 then
		local from = math.max(8, left)
		local to = math.min(w - 8, right - 122)
		local raised = math.min(to - from, (h + free.height - 16) * aspect)
		if raised > width then
			width = raised
			x = math.clamp((w - width) / 2, from, to - width)
			top = -free.height
		end
	end
	local height = width / aspect
	r.art = rect(x, top + (h - top - height) / 2, width, height)
	return r
end

function Layout.offset(r: any, x: number, y: number): (number, number)
	return -math.round(math.clamp(x, 0, 1) * (r.paperWidth - r.sheet.w)),
		-math.round(math.clamp(y, 0, 1) * (r.paperHeight - r.sheet.h))
end
return table.freeze(Layout)
