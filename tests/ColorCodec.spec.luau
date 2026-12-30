--!strict
local Codec = require("../src/shared/ArtworkCodec")
local Config = require("../src/shared/Config")
local Rules = require("../src/server/ProfileRules")
return function()
	for _, n in ipairs({ 32768, 65536 }) do
		local raw = buffer.create(n * 4)
		for _, colors in ipairs({ 1, 13, 64, 65, 4096, 4097 }) do
			for i = 0, n - 1 do
				local rgb = ((i % colors) * 7919) % 0x1000000
				buffer.writeu32(raw, 4 * i, 0xFF000000 + rgb)
			end
			local code = Codec.encode(raw)
			assert(#code <= Codec.maxBytes and not string.find(code, "[^A-Za-z0-9_%-]"))
			assert(string.sub(code, 1, 1) == (if n == 32768 then "A" else "B"))
			local decoded = assert(Codec.decode(code))
			assert(buffer.len(decoded) == n * 4)
			if colors <= 4096 then
				assert(buffer.tostring(raw) == buffer.tostring(decoded), "lost full-colour artwork")
			else
				for i = 0, n - 1 do
					local rgb = buffer.readu32(raw, i * 4)
					local expected = bit32.rshift(bit32.band(rgb, 0xF0F0F0F0), 4) * 17
					assert(buffer.readu32(decoded, i * 4) == expected)
				end
			end
			assert(not Codec.decode(string.sub(code, 1, -2)))
			assert(not Codec.decode(code .. "-"))
			assert(not Codec.decode("A" .. string.sub(code, 2, 7) .. "!" .. string.sub(code, 9)))
			if colors == 1 then
				assert(#code < 65, "long solid spans must compress")
			end
		end
	end
	-- Bad tag, truncated palette, unknown payload, oversized run, malformed index.
	for _, invalid in ipairs({
		"?AAAARAAA",
		"A--AAAAAA",
		"AAAAAAAAA",
		"AAAAAAAR" .. string.rep("A--", 9),
		"AAAAAAAP" .. string.rep("B", 32768),
		"AAAAAAAR_AA",
		"A" .. string.rep("0", Codec.maxBytes),
	}) do
		assert(not Codec.decode(invalid))
	end
	assert(Codec.maxBytes * Config.MaxSaved < 3000000)
	assert(Rules.save(Rules.make(), { id = "bad", pixels = string.rep("B", Codec.maxBytes + 1) }) ~= "ok")
end
