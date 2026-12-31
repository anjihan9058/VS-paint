--!strict
-- Where the shared quiz stands, with its board and its desks. Server and client use the same numbers.
local Place = {}

Place.x, Place.z, Place.radius = -133, 50, 38
-- Turned so its open side faces the middle of the lobby floor.
Place.yaw = 99.4
-- Drawing tables in two rows, all facing the board. `x`, `z` is the stool; the table stands in front of it.
Place.desks = table.freeze({
	{ x = -8, z = 4 },
	{ x = 8, z = 4 },
	{ x = -24, z = 1 },
	{ x = 24, z = 1 },
	{ x = -9, z = 21 },
	{ x = 9, z = 21 },
	{ x = -26, z = 16 },
	{ x = 26, z = 16 },
})
-- Somebody this close to a stool has that desk.
Place.reach = 5
Place.colors = table.freeze({ "FFC845", "5AA9F7", "B48CF2", "4FCFAE", "FF7A59", "FF8FB8", "4FCFAE", "FFC845" })
Place.board = table.freeze({ z = -27, y = 20.4, w = 60, h = 34 })
-- Where the shortcut from the lobby puts people: just inside, facing the board.
Place.door = table.freeze({ x = 0, z = 28 })
-- The picture is sent to people this close to the middle, and to nobody else.
Place.near = 86

local a = math.rad(Place.yaw)
local cos, sin = math.cos(a), math.sin(a)

-- From the quiz floor to the world.
function Place.out(lx: number, lz: number): (number, number)
	return Place.x + lx * cos + lz * sin, Place.z - lx * sin + lz * cos
end

-- From the world to the quiz floor: x runs along the board and z away from it.
function Place.within(x: number, z: number): (number, number)
	local dx, dz = x - Place.x, z - Place.z
	return dx * cos - dz * sin, dx * sin + dz * cos
end

function Place.distance(x: number, z: number): number
	return math.sqrt((x - Place.x) ^ 2 + (z - Place.z) ^ 2)
end

function Place.inside(x: number, z: number): boolean
	return Place.distance(x, z) <= Place.radius
end

-- The desk somebody is at, or zero.
function Place.desk(x: number, z: number): number
	local lx, lz = Place.within(x, z)
	for i, desk in ipairs(Place.desks) do
		if (lx - desk.x) ^ 2 + (lz - desk.z) ^ 2 <= Place.reach ^ 2 then
			return i
		end
	end
	return 0
end

-- A straight view of the board. `top` and `foot` are the parts of the screen, from 0 to 1, to keep clear of it.
-- `wide` steps back until the desks are in the picture too. For the usual field of view of 70 degrees.
-- Also returns how wide the board then looks, as a part of the screen.
function Place.camera(aspect: number, top: number, foot: number, wide: boolean?): (Vector3, Vector3, number)
	local b = Place.board
	local half = math.tan(math.rad(35))
	local free = math.max(0.3, 1 - top - foot)
	local far = math.max((b.h + 3) / (2 * half * free), (b.w + 4) / (2 * half * aspect))
	if wide then
		far = math.max(far, 58)
	end
	-- Level with the middle of the free part, the middle of the board.
	local lift = (top - foot) * half * far
	local x, z = Place.out(0, b.z + far)
	local fx, fz = Place.out(0, b.z)
	local y = 17
	local tilt = math.atan2(b.y - y, far) + math.atan2(lift, far)
	return Vector3.new(x, y, z), Vector3.new(fx, y + math.tan(tilt) * far, fz), (b.w + 3.4) / (2 * half * far * aspect)
end

-- Upright screens: the board across the whole width, its middle at `middle` from the top (0 to 1), desks below it.
-- From the front of the floor, so the view opens up instead of moving out among the trees. The last value is that
-- field of view, in degrees.
function Place.upright(aspect: number, middle: number): (Vector3, Vector3, number)
	local b = Place.board
	local far, y = 58, 13.5
	local half, tilt = 0, 0
	local near = far
	for _ = 1, 4 do
		half = (b.w + 1) / (2 * near * aspect)
		tilt = math.atan2(b.y - y, far) - math.atan((1 - 2 * middle) * half)
		-- Looking down brings the top edge closer. That edge has to fit as well.
		near = math.min(far, far * math.cos(tilt) + (b.y + b.h / 2 - y) * math.sin(tilt))
	end
	local x, z = Place.out(0, b.z + far)
	local fx, fz = Place.out(0, b.z)
	return Vector3.new(x, y, z), Vector3.new(fx, y + math.tan(tilt) * far, fz), math.deg(2 * math.atan(half))
end

return table.freeze(Place)
