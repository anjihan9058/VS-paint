--!strict
local Layout = require("../src/shared/DrawingLayout")

return function()
	for _, viewport in ipairs({
		{ 320, 540 },
		{ 360, 688 },
		{ 390, 785 },
		{ 412, 860 },
		{ 568, 236 },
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
			{ left = w * 0.7, right = w, height = 36 },
		}) do
			for _, mode in ipairs({ 2, 4 }) do
				local bar: any = if free then free else nil
				local layout = Layout.compute(w, h, mode, bar)
				local touch = { layout.home, layout.minus, layout.plus, layout.page, layout.brush, layout.done }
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
				assert(sheet.h == sheet.w * (if mode == 2 then 2 else 1))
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
	-- The paper uses most of a computer window: 261 and 522 wide on a 1039 by 538 screen.
	local free = { left = 116, right = 1039, height = 58 }
	assert(Layout.compute(1039, 480, 2, free).sheet.h >= 520)
	assert(Layout.compute(1039, 480, 4, free).sheet.w >= 520)
end
