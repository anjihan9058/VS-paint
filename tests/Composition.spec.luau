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
						local piece = buffer.create(65536)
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
			assert(buffer.len(output) == mode * 65536)
			for i = 1, mode do
				assert(buffer.tostring(Math.crop(output, mode, i)) == buffer.tostring(slots[i]))
			end
			for y = 0, mode * 64 - 1 do
				for x = 0, 255 do
					local owner = 1 + math.floor(x / 128)
					if mode == 4 and y >= 128 then
						owner += 2
					end
					local localOffset = (y % 128) * 128 + x % 128
					assert(buffer.readu32(output, (y * 256 + x) * 4) == buffer.readu32(slots[owner], localOffset * 4))
				end
			end
		end
		permutations(1)
		assert(seen == (if mode == 2 then 2 else 24))
		slots[2] = nil
		local empty = Math.compose(mode, slots)
		assert(buffer.readu32(empty, 512) == 0xFFFFFFFF and buffer.readu32(empty, 508) ~= 0xFFFFFFFF)
	end
end
