--!strict
-- Pixel-valued safe-area geometry. The document stays in logical coordinates on rotation.
local Layout = {}

function Layout.compute(w: number, h: number, mode: number): any
	local wide = w >= 520 and w > h * 1.17
	local r: any = { wide = wide, tools = {}, swatches = {} }
	local function rect(x: number, y: number, width: number, height: number)
		return { x = math.round(x), y = math.round(y), w = math.floor(width), h = math.floor(height) }
	end
	local function fit(x: number, y: number, width: number, height: number)
		local ratio = if mode == 2 then 2 else 1
		local u = math.max(1, math.floor(math.min(width, height / ratio)))
		r.sheet = rect(x + (width - u) / 2, y + (height - u * ratio) / 2, u, u * ratio)
	end
	local top = 58
	if wide then
		-- The picker and clear buttons need a fourth row, so very short screens keep the six core tools.
		local columns = if h >= 272 then 2 else 3
		local toolCount = if h >= 318 then 8 else 6
		local rowCount = toolCount / columns
		local pitch = math.clamp(math.floor((h - top - 26) / (rowCount + 1)), 48, if w >= 800 then 78 else 52)
		local leftWidth = pitch * columns
		local rightCols = if w >= 950 then 6 else math.clamp(math.floor(w / 175), 3, 5)
		local rightPitch = if w >= 950 then math.clamp(math.floor((h - top - 140) / 4), 48, 58) else 48
		local gap = if pitch >= 56 then 9 else 4
		local rightGap = if rightPitch > 50 then 6 else 3
		local rightRows = math.clamp(math.floor((h - top - 104) / rightPitch), 1, math.ceil(24 / rightCols))
		local rightWidth = rightCols * rightPitch
		local leftX = math.max(if w >= 950 then 22 else 8, math.floor((w - 1240) / 2))
		local rightX = w - leftX - rightWidth + rightGap
		local leftY = math.max(top, math.floor((h + top - (rowCount + 1) * pitch) / 2))
		for i = 0, toolCount - 1 do
			table.insert(
				r.tools,
				rect(leftX + i % columns * pitch, leftY + math.floor(i / columns) * pitch, pitch - gap, pitch - gap)
			)
		end
		local sy = leftY + rowCount * pitch
		r.minus = rect(leftX, sy, leftWidth / 2 - gap, pitch - gap)
		r.plus = rect(leftX + leftWidth / 2, sy, leftWidth / 2 - gap, pitch - gap)
		local rightY = math.max(top, math.floor((h + top - rightRows * rightPitch - 100) / 2))
		for i = 0, rightCols * rightRows - 1 do
			table.insert(
				r.swatches,
				rect(
					rightX + i % rightCols * rightPitch,
					rightY + math.floor(i / rightCols) * rightPitch,
					rightPitch - rightGap,
					rightPitch - rightGap
				)
			)
		end
		local y = rightY + rightRows * rightPitch
		r.page = rect(rightX, y, rightWidth - rightGap - 52, 44)
		r.brush = rect(rightX + rightWidth - rightGap - 45, y, 45, 44)
		r.done = rect(rightX, y + 51, rightWidth - rightGap, 47)
		fit(leftX + leftWidth + 24, top + 10, rightX - leftX - leftWidth - 52, h - top - 30)
	else
		local span = math.min(620, w - 12)
		local x = (w - span) / 2
		local cols = math.max(6, math.floor(span / 49))
		local rows = if h >= 495 then 2 else 1
		local bottomY = h - 52
		local sy = bottomY - rows * 49 - 4
		local toolY = sy - 52
		local toolCount = math.clamp(math.floor(span / 49), 6, 8)
		for i = 0, toolCount - 1 do
			table.insert(r.tools, rect(x + i * span / toolCount, toolY, span / toolCount - 5, 46))
		end
		local sw = span / cols
		for i = 0, cols * rows - 1 do
			table.insert(r.swatches, rect(x + i % cols * sw, sy + math.floor(i / cols) * 49, sw - 5, 44))
		end
		local pitch = math.min(65, math.floor(span * 0.16))
		r.minus = rect(x, bottomY, pitch - 5, 44)
		r.plus = rect(x + pitch, bottomY, pitch - 5, 44)
		r.brush = rect(x + pitch * 2, bottomY, pitch - 5, 44)
		r.page = rect(x + pitch * 3, bottomY, (span - pitch * 3) * 0.45 - 5, 44)
		local doneX = pitch * 3 + (span - pitch * 3) * 0.45
		r.done = rect(x + doneX, bottomY, span - doneX - 5, 44)
		fit(18, top + 9, w - 36, toolY - top - 25)
	end
	return r
end

return table.freeze(Layout)
