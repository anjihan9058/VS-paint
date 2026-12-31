--!strict
local Layout = require("../src/shared/QuizLayout")
local Lobby = require("../src/shared/LobbyLayout")

return function()
	for _, viewport in ipairs({
		{ 320, 540 },
		{ 498, 302 },
		{ 714, 380 },
		{ 685, 280 },
		{ 390, 844 },
		{ 360, 690 },
		{ 414, 850 },
		{ 568, 236 },
		{ 667, 308 },
		{ 728, 340 },
		{ 812, 375 },
		{ 820, 1020 },
		{ 970, 685 },
		{ 1280, 667 },
		{ 1920, 1040 },
	}) do
		local width, height = viewport[1], viewport[2]
		local hud = Lobby.compute(width, height, nil, true)
		assert(hud.quizW >= 74 and hud.quizX >= 0 and hud.quizX + hud.quizW < hud.menuX)
		assert(hud.moneyY > hud.menuY + hud.size or hud.moneyX + hud.wallet < hud.quizX)
		local scale = math.min(1, (height - 20) / Layout.minimum(width, height))
		local w = math.min(1110, math.floor((width - 22) / scale))
		local h = math.min(697, math.floor((height - 20) / scale))
		for _, aspect in ipairs({ 1, 2 }) do
			local r = Layout.compute(w, h, aspect)
			assert(r.frameX >= 8 and r.frameY >= 64 and r.pw >= 120 and r.ph >= 90)
			assert(r.frameX + r.pw <= w - 8 and r.frameY + r.ph <= h - 10)
			if r.side then
				assert(r.sourceY + 42 <= 57 and r.sourceRight - 226 >= 250)
				assert(r.frameX + r.pw + 10 < r.x)
			else
				assert(r.sourceY + 42 <= r.y and r.frameY + r.ph + 12 <= r.sourceY)
			end
			assert(math.abs(r.pw - r.ph * aspect) <= 1)
			assert(
				#r.buttons == 2
					and r.fieldH >= 44
					and r.hintH >= 36
					and r.fieldY >= r.y + r.before + r.hintH
					and r.fieldY + r.fieldH < r.buttons[1].y
			)
			for _, b in ipairs(r.buttons) do
				assert(b.w >= 84 and b.h >= 44 and b.x >= 8 and b.y >= 64)
				assert(b.x + b.w <= w - 8 and b.y + b.h <= h - 14)
				assert(b.x >= r.frameX + r.pw + 6 or b.y >= r.sourceY + 42)
			end
		end
	end
end
