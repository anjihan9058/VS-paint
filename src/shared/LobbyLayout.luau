--!strict
-- Coordinates are relative to the safe area below Roblox's own controls.
local Layout = {}

function Layout.compute(w: number, h: number, free: { left: number, right: number, height: number }?, touch: boolean?)
	local small = h < 440 or w < 640
	local size = if small then 44 else 50
	local gap = if small then 6 else 9
	local pad = if small then 8 else 14
	local quiz = if small then math.min(90, w - pad * 2 - (size + gap) * 4) else 116
	local menu = size * 4 + gap * 4 + quiz
	local wallet = if small then 126 else 166
	local raised = free and free.height >= size + 6 and math.min(w, free.right) - free.left >= menu + pad * 2
	local right = math.floor(if raised and free then math.min(w, free.right) else w) - pad
	local top = if raised and free then -math.floor((free.height + size) / 2) else pad
	local stack = right - menu - gap - wallet < (if raised and free then free.left else 0) + pad
	local y = math.max(pad, top + size + gap + 3)
	local moneyX = if stack then right - wallet else right - menu - gap - wallet
	local moneyY = if stack then y else top + math.floor((size - 36) / 2)
	if stack then
		y += 43
	end
	-- Start buttons sit next to the jump button, under the right thumb. Roblox draws jump smaller on phones.
	local phone = math.min(w, h) <= 500
	local jump = if touch then (if phone then { w = 95, h = 90 } else { w = 170, h = 210 }) else nil
	local startW, startH = if small then 92 else 124, if small then 48 else 56
	local both = startW * 2 + gap + 2
	-- Upright screens have no room between the joystick and jump, so there the buttons go above jump.
	local above = jump and w * 0.4 + both + 14 + jump.w > w
	local startX = w - pad - both - (if jump and not above then jump.w + 14 - pad else 0)
	local startY = h - pad - startH - (if jump and above then jump.h + 14 - pad else 0)
	-- The waiting card is a thin strip along the bottom, in the middle, between the joystick and jump.
	local bottom = startY + startH
	local from = if above then pad else math.floor(w * 0.3)
	local to = if jump and not above then w - jump.w - 14 else w - pad
	local function strip(want: number): { x: number, y: number, w: number, h: number }
		local width = math.min(want, math.max(330, to - from), w - pad * 2)
		local x = math.min(math.max(math.floor((w - width) / 2), from), to - width)
		return { x = x, y = bottom - 52, w = width, h = 52 }
	end
	-- On the quiz floor: the picture again, for when the big sheet is out of view.
	local tall = above or w < 480
	local peekH = math.floor(math.min(if tall then (w - 24) / 2 else 124, 150, bottom - 52 - 10 - y))
	local peek: any = { x = if tall then math.floor(w / 2) - peekH else 14, y = y, w = peekH * 2, h = peekH }
	peek.choices, peek.sentences = {}, {}
	local step = math.min(34, math.floor((bottom - 52 - y - peekH - 12) / 4))
	for i = 0, 3 do
		-- Under the picture on upright screens, beside it on wide ones.
		local row = math.floor(i / 2)
		local half = math.floor((peek.w - 6) / 2)
		peek.choices[i + 1] = if tall
			then { x = peek.x + i % 2 * (half + 6), y = y + peekH + 12 + row * 36, w = half, h = 30 }
			else {
				x = peek.x + peek.w + 12,
				y = y + i * math.floor(peekH / 4),
				w = 92,
				h = math.floor(peekH / 4) - 3,
			}
		-- Whole sentences: one under another, as wide as they need for two lines.
		peek.sentences[i + 1] = if tall
			then { x = peek.x, y = y + peekH + 12 + i * step, w = peek.w, h = step - 4 }
			else {
				x = peek.x + peek.w + 12,
				y = y + i * math.floor(peekH / 4),
				w = math.min(230, w - 14 - peek.x - peek.w - 12),
				h = math.floor(peekH / 4) - 3,
			}
	end
	return {
		together = { x = right - 148, y = y, w = 148, h = 44 },
		peek = peek,
		quizX = right - menu,
		quizW = quiz,
		menuX = right - menu + quiz + gap,
		menuY = top,
		size = size,
		gap = gap,
		moneyX = moneyX,
		moneyY = moneyY,
		wallet = wallet,
		y = y,
		jump = jump,
		queue = strip(356),
		welcome = strip(376),
		start = {
			{ x = startX, y = startY, w = startW, h = startH },
			{ x = startX + startW + gap + 2, y = startY, w = startW, h = startH },
		},
		small = small,
	}
end

-- The private gallery shows one original at a time, beside the list on landscape
-- screens and above it in portrait. Dimensions are inside the modal.
function Layout.gallery(w: number, h: number)
	local side = w >= 600 or w > h
	local compact = w >= 590 and h <= 480
	local room = h - 104
	local listW = if side then math.clamp(math.floor(w * 0.29), 192, 335) else w - 20
	local frameW = if side then w - listW - 30 else w - 24
	local frameH = if side then room else math.floor(room * 0.57)
	return {
		width = frameW,
		height = if compact then h - 80 else frameH,
		compact = compact,
		listX = if side then frameW + 19 else 10,
		listY = if side then 70 else 80 + frameH,
		listW = listW,
		listH = if side then room else room - frameH - 10,
	}
end

return table.freeze(Layout)
