--!strict
local Codec = require("../src/shared/ArtworkCodec")

return function()
	local image = buffer.create(16384)
	for _, n in ipairs({ 1, 2, 36 }) do
		for i = 0, 16383 do
			buffer.writeu8(image, i, 1 + i % n)
		end
		local value = Codec.encode(image)
		assert(#value <= 16385)
		assert(string.sub(value, 1, 1) == (if n == 1 then "R" else "P"))
		assert(buffer.tostring(assert(Codec.decode(value))) == buffer.tostring(image))
	end
	for _, bad in ipairs({ "", "P", "R!", "R00", "P" .. string.rep("0", 16385), "R" .. string.rep("m0", 265) }) do
		assert(not Codec.decode(bad))
	end
end
