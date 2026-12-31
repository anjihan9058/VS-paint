--!strict
-- Keep the title field on screen while the picture keeps its true aspect ratio.
local Layout = {}
function Layout.minimum(w: number, h: number): number
	return if w >= 572 and w > 1.1 * h then 290 else 472
end

function Layout.compute(w: number, h: number, aspect: number): any
	local side = w >= 550 and w > h * 1.1
	local top = 72
	local height = h - top - 15
	local controlsW = if side then math.clamp(math.floor(w * 0.38), 250, 390) else w - 28
	local controlsH = if side then height else math.clamp(math.floor(height * 0.48), 176, 310)
	local x = if side then w - controlsW - 14 else 14
	local y = h - controlsH - 15
	local spaceW = if side then x - 32 else w - 32
	local spaceH = if side then height - 14 else y - top - 68
	local pw = math.floor(math.min(spaceW - 6, spaceH * aspect))
	local ph = math.floor(pw / aspect)
	-- Keep a complete text field and two touch targets even in a 280px landscape safe area.
	local compact = controlsH < 236
	local before = if compact then 31 else 44
	local gap = if compact then 6 else 11
	local buttonH = if compact then 44 else 54
	local fieldH = if compact then 44 else 57
	local hintH = math.min(92, controlsH - before - buttonH - fieldH - 2 * gap)
	local blockH = before + hintH + buttonH + fieldH + 2 * gap
	local topPad = math.max(0, math.floor((controlsH - blockH) / 2))
	local fieldY = y + topPad + before + hintH + gap
	local submitY = fieldY + fieldH + gap
	local skipW = math.floor(controlsW * 0.35)
	local buttons = {
		{ x = x, y = submitY, w = skipW, h = buttonH },
		{ x = x + skipW + gap, y = submitY, w = controlsW - skipW - gap, h = buttonH },
	}
	return {
		side = side,
		frameX = math.floor(16 + (spaceW - pw) / 2),
		frameY = top + 7 + math.floor((spaceH - ph) / 2),
		pw = pw,
		ph = ph,
		sourceY = if side then 7 else top + spaceH + 20,
		sourceRight = w - 66,
		sourceW = spaceW,
		x = x,
		y = y,
		w = controlsW,
		h = controlsH,
		gap = gap,
		before = before,
		pad = topPad,
		fieldY = fieldY,
		fieldH = fieldH,
		hintH = hintH,
		buttons = buttons,
	}
end
return table.freeze(Layout)
