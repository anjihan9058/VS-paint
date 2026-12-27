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
		{ 820, 360 },
		{ 1024, 696 },
		{ 1039, 422 },
		{ 1280, 665 },
		{ 1920, 1000 },
	}) do
		local w, h = viewport[1], viewport[2]
		for _, mode in ipairs({ 2, 4 }) do
			local layout = Layout.compute(w, h, mode)
			local rects = { layout.minus, layout.plus, layout.page, layout.brush, layout.done }
			for _, r in ipairs(layout.tools) do
				table.insert(rects, r)
			end
			for _, r in ipairs(layout.swatches) do
				table.insert(rects, r)
			end
			local sheet = layout.sheet
			assert(sheet.h == sheet.w * (if mode == 2 then 2 else 1))
			table.insert(rects, sheet)
			for i, r in ipairs(rects) do
				assert(r.x >= 0 and r.y >= 50 and r.w >= 44 and r.h >= 44)
				assert(r.x + r.w <= w and r.y + r.h <= h)
				for j = 1, i - 1 do
					local s = rects[j]
					assert(r.x + r.w <= s.x or s.x + s.w <= r.x or r.y + r.h <= s.y or s.y + s.h <= r.y)
				end
			end
		end
	end
end
