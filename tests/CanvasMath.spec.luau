--!strict
local canvas = require("../src/shared/CanvasMath")
return function()
	assert(canvas.point(-1, -20, 153, 306) == 0)
	assert(canvas.point(153, 306, 153, 306) == 16383)
	assert(canvas.point(5000, 980, 375, 375) == 16383)
	assert(canvas.point(200, 200, 400, 400) == 64 * 128 + 64)
	assert(canvas.region(4, 4).x == 128 and canvas.region(4, 4).y == 128)
	assert(canvas.region(4, 4, true).x == 64 and canvas.region(2, 2, true).h == 128)
	assert(not pcall(canvas.region, 2, 3))
	for _, goal in ipairs({ 127, 127 * 128, 16383, 127 * 128 + 31 }) do
		local last, count = 0, 0
		canvas.line(0, goal, function(x, y)
			assert(math.abs(last % 128 - x) <= 1 and math.abs(math.floor(last / 128) - y) <= 1)
			last = y * 128 + x
			count += 1
		end)
		assert(last == goal and count == 128)
	end
end
