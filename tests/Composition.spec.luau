--!strict
local Math = require("../src/shared/CanvasMath")

return function()
	for _, mode in ipairs({ 2, 4 }) do
		local seen = 0
		local slots: { [number]: buffer } = {}
		local used: { [number]: boolean } = {}
		local function permutations(slot: number)
			if slot <= mode then
				for user = 1, mode do
					if not used[user] then
						used[user] = true
						local piece = buffer.create(16384 / mode)
						buffer.fill(piece, 0, user + 1)
						buffer.writeu8(piece, buffer.len(piece) - 1, user + 5)
						slots[slot] = piece
						permutations(slot + 1)
						used[user] = false
					end
				end
				return
			end
			seen += 1
			local output = Math.compose(mode, slots)
			for y = 0, 127 do
				for x = 0, 127 do
					local owner = 1 + math.floor(x / 64)
					if mode == 4 and y >= 64 then
						owner += 2
					end
					local localOffset = (y % (256 / mode)) * 64 + x % 64
					assert(buffer.readu8(output, y * 128 + x) == buffer.readu8(slots[owner], localOffset))
				end
			end
		end
		permutations(1)
		assert(seen == (if mode == 2 then 2 else 24))
		slots[2] = nil
		local empty = Math.compose(mode, slots)
		assert(buffer.readu8(empty, 64) == 1 and buffer.readu8(empty, 63) ~= 1)
	end
end
