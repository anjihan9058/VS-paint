--!strict
local canvas = require("../src/shared/CanvasMath")

return function()
	assert(canvas.point(-1, -20, 153, 306, 128, 2) == 0)
	assert(canvas.point(153, 306, 153, 306, 128, 2) == 8126)
	assert(canvas.point(153, 306, 153, 306, 128, 1) == 8191)
	assert(canvas.point(5000, 980, 375, 375, 64, 1) == 4095)
	assert(canvas.region(4, 4).x == 64 and canvas.region(4, 4).y == 64)
	assert(not pcall(canvas.region, 2, 3))
	for _, unit in ipairs({ 1, 2 }) do
		local last = 0
		local count = 0
		local goal = (128 - unit) * 64 + 64 - unit
		canvas.line(0, goal, unit, function(x, y)
			assert(math.abs(last % 64 - x) <= unit and math.abs(math.floor(last / 64) - y) <= unit)
			assert(x % unit == 0 and y % unit == 0)
			last = y * 64 + x
			count += 1
		end)
		assert(last == goal and count == 128 / unit)
	end
end
