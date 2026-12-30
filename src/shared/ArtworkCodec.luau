--!strict
-- Read both the original indexed sheets and the larger full-colour composites.
local ColorCodec = if script then require(script.Parent.ColorCodec) else require("./ColorCodec")
local Codec = { maxBytes = ColorCodec.maxBytes }
local count = 128 * 128

function Codec.encode(image: buffer): string
	if buffer.len(image) ~= count then
		return ColorCodec.encode(image)
	end
	local runs, raw = {}, {}
	local p = 0
	while p < count do
		local color = buffer.readu8(image, p)
		assert(color >= 1 and color <= 36)
		local stop = p + 1
		while stop < count and stop - p < 62 and buffer.readu8(image, stop) == color do
			stop += 1
		end
		local c = string.char(47 + color)
		table.insert(raw, string.rep(c, stop - p))
		table.insert(runs, string.char(47 + stop - p) .. c)
		p = stop
	end
	if #runs * 2 < count then
		return "R" .. table.concat(runs)
	end
	return "P" .. table.concat(raw)
end

function Codec.decode(encoded: any): buffer?
	if type(encoded) ~= "string" or #encoded <= 1 then
		return nil
	end
	local kind = string.sub(encoded, 1, 1)
	if kind ~= "P" and kind ~= "R" then
		return ColorCodec.decode(encoded)
	end
	if #encoded > count + 1 then
		return nil
	end
	if (kind == "P" and #encoded ~= count + 1) or (kind == "R" and #encoded % 2 ~= 1) then
		return nil
	end
	local output = buffer.create(count)
	local step = if kind == "R" then 2 else 1
	local p = 0
	for i = 2, #encoded, step do
		local run = if step == 2 then string.byte(encoded, i) - 47 else 1
		local color = string.byte(encoded, i + step - 1) - 47
		if run < 1 or run > 62 or color < 1 or color > 36 or p + run > count then
			return nil
		end
		buffer.fill(output, p, color, run)
		p += run
	end
	if p ~= count then
		return nil
	end
	return output
end

return table.freeze(Codec)
