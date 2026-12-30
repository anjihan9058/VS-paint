--!strict
local Layout = require("../src/shared/DrawingLayout")
local Lobby = require("../src/shared/LobbyLayout")

return function()
	for _, viewport in ipairs({
		{ 320, 540 },
		{ 360, 688 },
		{ 390, 785 },
		{ 412, 860 },
		{ 568, 236 },
		{ 666, 316 },
		{ 750, 323 },
		{ 604, 289 },
		{ 950, 340 },
		{ 675, 315 },
		{ 800, 340 },
		{ 820, 360 },
		{ 820, 1122 },
		{ 1024, 696 },
		{ 1039, 422 },
		{ 1039, 480 },
		{ 1280, 665 },
		{ 1920, 1000 },
	}) do
		local w, h = viewport[1], viewport[2]
		-- Without a free top bar, with a normal one, and with one that is mostly taken.
		for _, free in ipairs({
			false,
			{ left = 116, right = w, height = 58 },
			{ left = 164, right = w, height = 58 },
			{ left = w * 0.7, right = w, height = 36 },
		}) do
			for _, mode in ipairs({ 2, 4 }) do
				local bar: any = if free then free else nil
				local hud = Lobby.compute(w, h, bar)
				assert(hud.size >= 44 and hud.moneyX >= 0 and hud.menuX >= 0)
				for _, touch in ipairs({ true, false }) do
					local start = Lobby.compute(w, h, bar, touch)
					local a, b = start.start[1], start.start[2]
					assert(a.w >= 44 and a.h >= 44 and a.x + a.w < b.x and b.x + b.w <= w and b.y + b.h <= h)
					-- Clear of the menu, the wallet, the jump button and most of the joystick's side.
					assert(a.y >= start.y + 13 and a.x >= w * 0.3)
					local q = start.queue
					assert(q.x >= 0 and q.x + q.w <= w and q.y >= 0 and q.y + q.h <= h and q.w >= 280)
					if start.jump then
						assert(q.x + q.w <= w - start.jump.w or q.y + q.h <= h - start.jump.h)
						assert(b.x + b.w <= w - start.jump.w or b.y + b.h <= h - start.jump.h)
					end
				end
				if hud.menuY < 0 then
					assert(bar and hud.menuX >= bar.left and hud.menuY >= -bar.height)
				end
				for _, zoom in ipairs({ false, true }) do
					local layout = Layout.compute(w, h, mode, bar, zoom)
					local touch = {
						layout.home,
						layout.minus,
						layout.plus,
						layout.page,
						layout.brush,
						layout.zoomButton,
						layout.done,
					}
					for _, r in ipairs(layout.tools) do
						table.insert(touch, r)
					end
					for _, r in ipairs(layout.swatches) do
						table.insert(touch, r)
					end
					for _, r in ipairs(touch) do
						assert(r.w >= 44 and r.h >= 44)
					end
					local sheet = layout.sheet
					local ratio = if mode == 2 then 2 else 1
					assert(layout.paperHeight == layout.paperWidth * ratio)
					assert(layout.paperWidth >= sheet.w and layout.paperHeight >= sheet.h)
					if zoom then
						assert(layout.paperHeight == 2 * sheet.h)
						local x, y = Layout.offset(layout, -1, -1)
						assert(x == 0 and y == 0)
						x, y = Layout.offset(layout, 2, 2)
						assert(layout.paperHeight + y == sheet.h and layout.paperWidth + x == sheet.w)
					else
						assert(sheet.h == sheet.w * ratio)
					end
					local rects = table.clone(touch)
					for _, name in ipairs({ "sheet", "topic", "clock", "map", "seat" }) do
						table.insert(rects, layout[name])
					end
					for i, r in ipairs(rects) do
						assert(r.w > 0 and r.h > 0)
						assert(r.x >= 0 and r.x + r.w <= w and r.y + r.h <= h)
						if r.y < 0 then
							-- Anything in the top bar has to stay clear of the Roblox buttons.
							assert(bar and r.y >= -bar.height and r.x >= bar.left and r.x + r.w <= bar.right)
						end
						for j = 1, i - 1 do
							local s = rects[j]
							assert(r.x + r.w <= s.x or s.x + s.w <= r.x or r.y + r.h <= s.y or s.y + s.h <= r.y)
						end
					end
				end
			end
		end
	end
	-- The paper uses most of a computer window: 261 and 522 wide on a 1039 by 538 screen.
	local free = { left = 116, right = 1039, height = 58 }
	assert(Layout.compute(1039, 480, 2, free).sheet.h >= 520)
	assert(Layout.compute(1039, 480, 4, free).sheet.w >= 520)
end
