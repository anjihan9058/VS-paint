--!strict
-- Coordinates are relative to the safe area below Roblox's own controls.
local Layout = {}

function Layout.compute(w: number, h: number, free: { left: number, right: number, height: number }?, touch: boolean?)
	local small = h < 440 or w < 640
	local size = if small then 44 else 50
	local gap = if small then 6 else 9
	local pad = if small then 8 else 14
	-- Three equal buttons. The rest opens from them, in a drawer right below.
	local space = 10
	local menu = size * 3 + space * 2
	local wallet = if small then 126 else 166
	local raised = free and free.height >= size + 6 and math.min(w, free.right) - free.left >= menu + pad * 2
	local right = math.floor(if raised and free then math.min(w, free.right) else w) - pad
	local top = if raised and free then -math.floor((free.height + size) / 2) else pad
	local stack = right - menu - space - wallet < (if raised and free then free.left else 0) + pad
	local y = math.max(pad, top + size + gap + 3)
	local moneyX = if stack then right - wallet else right - menu - space - wallet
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
	-- On the quiz floor: one slim row to answer in, and the picture again when the big sheet is out of view.
	local tall = above or w < 480
	local answer = strip(360)
	local head = 44
	local room = answer.y - 12 - y - head
	local peek = if tall
		then { x = 8, y = y, w = w - 16, h = math.min(w - 16, room) }
		else { x = 14, y = y, w = math.min(360, room * 2, math.floor(w * 0.48)), h = math.min(180, room) }
	local function drawer(count: number, want: number): { x: number, y: number, w: number, h: number, tile: number }
		local tile = math.min(want, math.floor((w - 16 - 14 - (count - 1) * space) / count))
		local width = tile * count + (count - 1) * space + 14
		return { x = right - width, y = top + size + 9, w = width, h = size + 18, tile = tile }
	end
	return {
		-- How far up a page may reach: beside the Roblox buttons, when there is room.
		rise = if free then free.height else 0,
		tall = tall,
		head = head,
		quizzes = drawer(2, 146),
		more = drawer(3, 72),
		peek = peek,
		answer = answer,
		menuX = right - menu,
		menuY = top,
		size = size,
		gap = space,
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

-- While typing in the quiz: picture, clue and answer row all stay above the keyboard, whose top edge is at `edge`.
-- `wide` is the shape of the drawing: two halves side by side, or a square. `shift` is how far the phone pushed the
-- whole screen up to make room: that much of it is past the top edge.
function Layout.typing(w: number, tall: boolean, rise: number, edge: number, wide: boolean, shift: number): any
	local head, row = 44, 52
	if tall then
		local top = math.max(8, shift - rise + 8)
		local h = math.max(60, math.min((w - 16) / (if wide then 2 else 1), edge - top - head - row - 20))
		if shift > 0 then
			-- Down against the keyboard, where the eyes are.
			top = math.max(top, edge - 8 - row - 6 - head - h)
		end
		local y = top + head + h + 6
		return { art = { x = 8, y = top, w = w - 16, h = h }, bar = { x = 8, y = y, w = w - 16 } }
	end
	-- Sideways the picture takes the right, up beside the Roblox buttons. Clue and answer go under those.
	local top = if shift > 0 then shift - rise + 6 elseif rise > 0 then 6 - rise else 8
	local h = math.max(60, edge - top - 10)
	local pw = math.min(if wide then h * 2 else h, w - 270)
	local x = w - pw - 14
	local y = math.max(if shift > 0 then top else 8, edge - head - row - 14)
	return {
		art = { x = x, y = top, w = pw, h = if wide then math.min(h, pw / 2) else h },
		head = { x = 8, y = y, w = math.min(x - 24, 430) },
		bar = { x = 8, y = y + head + 4, w = math.min(x - 24, 430) },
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
