--!strict
-- Only the final pixels count. Erasing, filling or undoing can change progress.
local Challenge = {}
local goals = {
	{ title = "무지개", hint = "흰색을 빼고 네 가지 색을 써 봐요", short = "색", target = 4 },
	{
		title = "구석구석",
		hint = "내 종이를 네 칸으로 나눠 모든 칸에 그려요",
		short = "칸",
		target = 4,
	},
	{
		title = "이어 그리기",
		hint = "분홍 눈금 두 곳까지 선을 이어 봐요",
		short = "연결",
		target = 2,
	},
}
Challenge.goals = goals

-- Marks are centred on the partner-facing edge, in logical paper coordinates.
function Challenge.marks(slot: number, mode: number)
	local x = if slot % 2 == 1 then 127 else 0
	if mode == 2 then
		return { { x = x, y = 32 }, { x = x, y = 96 } }
	end
	return { { x = x, y = 64 }, { x = 64, y = if slot <= 2 then 127 else 0 } }
end

function Challenge.progress(id: number, pixels: buffer, slot: number, mode: number): number
	local total = 0
	if id == 3 then
		for _, mark in ipairs(Challenge.marks(slot, mode)) do
			local vertical = mark.x ~= 64
			for d = -8, 7 do
				local index = mark.y * 128 + mark.x + d * (if vertical then 128 else 1)
				if buffer.readu32(pixels, index * 4) ~= 0xFFFFFFFF then
					total += 1
					break
				end
			end
		end
		return total
	end
	local counts: { [number]: number } = {}
	for i = 0, 128 * 128 - 1 do
		local color = buffer.readu32(pixels, 4 * i)
		if color ~= 0xFFFFFFFF then
			local key = if id == 1 then color else math.floor(i % 128 / 64) + (if i >= 8192 then 2 else 0)
			counts[key] = (counts[key] or 0) + 1
			if counts[key] == 4 then
				total += 1
				if total == goals[id].target then
					break
				end
			end
		end
	end
	return total
end

return table.freeze(Challenge)
