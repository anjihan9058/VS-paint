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
function Challenge.marks(slot: number, height: number)
	local x = if slot % 2 == 1 then 63 else 0
	if height == 128 then
		return { { x = x, y = 32 }, { x = x, y = 96 } }
	end
	return { { x = x, y = 32 }, { x = 32, y = if slot <= 2 then 63 else 0 } }
end

function Challenge.progress(id: number, pixels: buffer, slot: number): number
	local height = buffer.len(pixels) / 64
	local total = 0
	if id == 3 then
		for _, mark in ipairs(Challenge.marks(slot, height)) do
			local vertical = mark.x ~= 32
			for d = -5, 4 do
				local index = mark.y * 64 + mark.x + d * (if vertical then 64 else 1)
				if buffer.readu8(pixels, index) ~= 1 then
					total += 1
					break
				end
			end
		end
		return total
	end
	local counts: { [number]: number } = {}
	for i = 0, buffer.len(pixels) - 1 do
		local color = buffer.readu8(pixels, i)
		if color ~= 1 then
			local key = if id == 1 then color else math.floor(i % 64 / 32) + (if i >= height * 32 then 2 else 0)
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
