--!strict
-- Keep choices on screen while the picture keeps its true aspect ratio.
local Layout = {}
function Layout.minimum(w: number, h: number): number
	return if w >= 572 and w > 1.1 * h then 290 else 472
end

function Layout.compute(w: number, h: number, aspect: number): any
	local side = w >= 550 and w > h * 1.1
	local top = 72
	local height = h - top - 15
	local choicesW = if side then math.clamp(math.floor(w * 0.38), 250, 390) else w - 28
	local choiceH = if side then height else math.clamp(math.floor(height * 0.48), 176, 310)
	local x = if side then w - choicesW - 14 else 14
	local y = h - choiceH - 15
	local spaceW = if side then x - 32 else w - 32
	local spaceH = if side then height - 14 else y - top - 68
	local pw = math.floor(math.min(spaceW - 6, spaceH * aspect))
	local ph = math.floor(pw / aspect)
	local columns = if choiceH >= 313 then 1 else 2
	local rows = 4 / columns
	local gap = if choiceH < 238 then 8 else 12
	local before = if choiceH < 230 then 41 else 57
	local after = if choiceH < 230 then 32 else 44
	local bh = math.min(73, math.floor((choiceH - before - after - (rows - 1) * gap) / rows))
	local bw = math.floor((choicesW - gap * (columns - 1)) / columns)
	local buttons = {}
	for i = 1, 4 do
		table.insert(buttons, {
			x = x + (i - 1) % columns * (bw + gap),
			y = y + before + math.floor((i - 1) / columns) * (bh + gap),
			w = bw,
			h = bh,
		})
	end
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
		w = choicesW,
		h = choiceH,
		gap = gap,
		before = before,
		after = after,
		buttons = buttons,
	}
end
return table.freeze(Layout)
