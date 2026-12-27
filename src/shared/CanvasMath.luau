--!strict
local CanvasMath = {}

export type Rect = { x: number, y: number, w: number, h: number, label: string }
local labels = { "왼쪽 위", "오른쪽 위", "왼쪽 아래", "오른쪽 아래" }

function CanvasMath.region(mode: number, slot: number): Rect
	assert((mode == 2 or mode == 4) and slot % 1 == 0 and slot >= 1 and slot <= mode)
	local height = if mode == 2 then 128 else 64
	local name = if mode == 2 then (if slot == 1 then "왼쪽" else "오른쪽") else labels[slot]
	return {
		x = (slot - 1) % 2 * 64,
		y = math.floor((slot - 1) / 2) * 64,
		w = 64,
		h = height,
		label = name,
	}
end

-- px,py are relative to the near corner. Dragging off the sheet keeps the last pixel in bounds.
function CanvasMath.point(px: number, py: number, width: number, height: number, h: number, unit: number): number
	assert(width > 0 and height > 0 and (unit == 1 or unit == 2))
	local x = math.clamp(math.floor(px * 64 / width / unit) * unit, 0, 64 - unit)
	local y = math.clamp(math.floor(py * h / height / unit) * unit, 0, h - unit)
	return y * 64 + x
end

function CanvasMath.line(a: number, b: number, unit: number, stamp: (number, number) -> ())
	local x, y = math.floor(a % 64 / unit), math.floor(a / 64 / unit)
	local tx, ty = math.floor(b % 64 / unit), math.floor(b / 64 / unit)
	local dx, dy = math.abs(tx - x), -math.abs(ty - y)
	local sx, sy = math.sign(tx - x), math.sign(ty - y)
	local err = dx + dy
	while true do
		stamp(x * unit, y * unit)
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
	local image = buffer.create(128 * 128)
	buffer.fill(image, 0, 1)
	for index = 1, mode do
		local rect = CanvasMath.region(mode, index)
		local data = pieces[index]
		if data then
			assert(buffer.len(data) == rect.w * rect.h)
			for y = 0, rect.h - 1 do
				buffer.copy(image, rect.x + (y + rect.y) * 128, data, y * rect.w, rect.w)
			end
		end
	end
	return image
end

-- Cut one participant's region back out of the finished sheet.
function CanvasMath.crop(image: buffer, mode: number, slot: number): buffer
	assert(buffer.len(image) == 128 * 128)
	local rect = CanvasMath.region(mode, slot)
	local output = buffer.create(rect.w * rect.h)
	for y = 0, rect.h - 1 do
		buffer.copy(output, y * rect.w, image, rect.x + (y + rect.y) * 128, rect.w)
	end
	return output
end

return table.freeze(CanvasMath)
