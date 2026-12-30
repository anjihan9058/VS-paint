--!strict
-- Printable and JSON-safe. A/B = 2/4 players, two digits for palette size - 1,
-- four per RGB entry. P stores indices, R stores (index, run length - 1).
local ColorCodec = {}
ColorCodec.maxBytes = 4 + 4096 * 4 + 256 * 256 * 2

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local digits: { [number]: string } = {}
local values: { [number]: number } = {}
for i = 0, 63 do
	digits[i] = string.sub(alphabet, i + 1, i + 1)
	values[string.byte(alphabet, i + 1)] = i
end

local function pair(n: number): string
	return digits[math.floor(n / 64)] .. digits[n % 64]
end

local function read(s: string, i: number): number
	return values[string.byte(s, i)] * 64 + values[string.byte(s, i + 1)]
end

-- Preserve up to 4096 distinct colours exactly. On an exceptionally complex
-- composite reduce to RGB444 so 20 worst-case works still fit in one profile.
local function encode(image: buffer, count: number, reduce: boolean): string?
	local ids: { [number]: number } = {}
	local palette: { string } = {}
	local indices = buffer.create(count * 2)
	local runs, prev, length = 0, -1, 0
	for i = 0, count - 1 do
		local rgb = buffer.readu32(image, i * 4) % 0x1000000
		if reduce then
			rgb = bit32.rshift(bit32.band(rgb, 0xF0F0F0), 4) * 17
		end
		local id = ids[rgb]
		if not id then
			if #palette == 4096 then
				return nil
			end
			id = #palette
			ids[rgb] = id
			table.insert(palette, pair(math.floor(rgb / 4096)) .. pair(rgb % 4096))
		end
		buffer.writeu16(indices, i * 2, id)
		if id ~= prev or length == 4096 then
			runs += 1
			prev, length = id, 0
		end
		length += 1
	end
	local wide = #palette > 64
	local stride = if wide then 2 else 1
	local packed = runs * (stride + 2) < count * stride
	local parts = table.create(if packed then runs else count)
	local codes: { [number]: string } = {}
	for i = 0, #palette - 1 do
		codes[i] = if wide then pair(i) else digits[i]
	end
	local at = 0
	while at < count do
		local id = buffer.readu16(indices, at * 2)
		local stop = at + 1
		if packed then
			while stop < count and stop - at < 4096 and buffer.readu16(indices, stop * 2) == id do
				stop += 1
			end
			table.insert(parts, codes[id] .. pair(stop - at - 1))
		else
			table.insert(parts, codes[id])
		end
		at = stop
	end
	return (if count == 32768 then "A" else "B")
		.. pair(#palette - 1)
		.. table.concat(palette)
		.. (if packed then "R" else "P")
		.. table.concat(parts)
end

function ColorCodec.encode(image: buffer): string
	local count = buffer.len(image) / 4
	assert(count == 32768 or count == 65536)
	return encode(image, count, false) or assert(encode(image, count, true))
end

function ColorCodec.decode(s: string): buffer?
	if #s < 9 or #s > ColorCodec.maxBytes or string.find(s, "[^A-Za-z0-9_%-]") then
		return nil
	end
	local header = string.sub(s, 1, 1)
	if header ~= "A" and header ~= "B" then
		return nil
	end
	local count = if header == "A" then 32768 else 65536
	local n = read(s, 2) + 1
	local start = 4 + n * 4
	local mode = string.sub(s, start, start)
	if mode ~= "P" and mode ~= "R" then
		return nil
	end
	local width = if n > 64 then 2 else 1
	local stride = width + (if mode == "P" then 0 else 2)
	if (#s - start) % stride ~= 0 or (mode == "P" and #s - start ~= count * stride) then
		return nil
	end
	local palette: { [number]: number } = {}
	for i = 0, n - 1 do
		local at = 4 + i * 4
		palette[i] = 0xFF000000 + read(s, at) * 4096 + read(s, at + 2)
	end
	local image = buffer.create(count * 4)
	local pos = 0
	for i = start + 1, #s, stride do
		local id = if width == 2 then read(s, i) else values[string.byte(s, i)]
		local run = if mode == "R" then read(s, i + width) + 1 else 1
		if id >= n or pos + run > count then
			return nil
		end
		local color = palette[id]
		for j = pos, pos + run - 1 do
			buffer.writeu32(image, j * 4, color)
		end
		pos += run
	end
	if pos ~= count then
		return nil
	end
	return image
end
return table.freeze(ColorCodec)
