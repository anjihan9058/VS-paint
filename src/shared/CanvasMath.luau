--!strict
local CanvasMath = {}

export type Rect = { x: number, y: number, w: number, h: number, label: string }
local labels = { "왼쪽 위", "오른쪽 위", "왼쪽 아래", "오른쪽 아래" }

function CanvasMath.region(mode: number, slot: number, legacy: boolean?): Rect
	assert((mode == 2 or mode == 4) and slot % 1 == 0 and slot >= 1 and slot <= mode)
	local width = if legacy then 64 else 128
	local height = if legacy and mode == 4 then 64 else 128
	local name = if mode == 2 then (if slot == 1 then "왼쪽" else "오른쪽") else labels[slot]
	return {
		x = (slot - 1) % 2 * width,
		y = math.floor((slot - 1) / 2) * height,
		w = width,
		h = height,
		label = name,
	}
end

-- px,py are relative to the near corner. Dragging off the sheet keeps the last pixel in bounds.
function CanvasMath.point(px: number, py: number, width: number, height: number): number
	assert(width > 0 and height > 0)
	return math.clamp(math.floor(py * 128 / height), 0, 127) * 128 + math.clamp(math.floor(px * 128 / width), 0, 127)
end

function CanvasMath.line(a: number, b: number, stamp: (number, number) -> ())
	local x, y = a % 128, math.floor(a / 128)
	local tx, ty = b % 128, math.floor(b / 128)
	local dx, dy = math.abs(tx - x), -math.abs(ty - y)
	local sx, sy = math.sign(tx - x), math.sign(ty - y)
	local err = dx + dy
	while true do
		stamp(x, y)
		if x == tx and y == ty then
			break
		end
		local twice = 2 * err
		if twice >= dy then
			err += dy
			x += sx
		end
		if twice <= dx then
			err += dx
			y += sy
		end
	end
end

function CanvasMath.compose(mode: number, pieces: { [number]: buffer }): buffer
	assert(mode == 2 or mode == 4)
	local image = buffer.create(mode * 128 * 128 * 4)
	buffer.fill(image, 0, 255)
	for index = 1, mode do
		local rect = CanvasMath.region(mode, index)
		local data = pieces[index]
		if data then
			assert(buffer.len(data) == 128 * 128 * 4)
			for y = 0, 127 do
				buffer.copy(image, ((y + rect.y) * 256 + rect.x) * 4, data, y * 512, 512)
			end
		end
	end
	return image
end

function CanvasMath.crop(image: buffer, mode: number, slot: number): buffer
	assert(buffer.len(image) == mode * 128 * 128 * 4)
	local rect = CanvasMath.region(mode, slot)
	local output = buffer.create(128 * 128 * 4)
	for y = 0, 127 do
		buffer.copy(output, y * 512, image, ((y + rect.y) * 256 + rect.x) * 4, 512)
	end
	return output
end

return table.freeze(CanvasMath)
