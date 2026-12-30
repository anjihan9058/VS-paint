--!strict
-- Coordinates are relative to the safe area below Roblox's own controls.
local Layout = {}

function Layout.compute(w: number, h: number, free: { left: number, right: number, height: number }?)
	local small = h < 440 or w < 640
	local size = if small then 44 else 50
	local gap = if small then 6 else 9
	local pad = if small then 8 else 14
	local menu = size * 4 + gap * 3
	local wallet = if small then 126 else 166
	local raised = free and free.height >= size + 6 and math.min(w, free.right) - free.left >= menu + pad * 2
	local right = math.floor(if raised and free then math.min(w, free.right) else w) - pad
	local top = if raised and free then -math.floor((free.height + size) / 2) else pad
	local stack = right - menu - gap - wallet < (if raised and free then free.left else 0) + pad
	local y = math.max(pad, top + size + gap + 3)
	local row = if small then 54 else 72
	local width = if small then menu else 286
	local moneyX = if stack then right - wallet else right - menu - gap - wallet
	local moneyY = if stack then y else top + math.floor((size - 36) / 2)
	if stack then
		y += 43
	end
	return {
		menuX = right - menu,
		menuY = top,
		size = size,
		gap = gap,
		moneyX = moneyX,
		moneyY = moneyY,
		wallet = wallet,
		x = right - width,
		y = y,
		width = width,
		row = row,
		small = small,
	}
end

return table.freeze(Layout)
