--!strict
-- Where the shared quiz stands, with its board and its desks. Server and client use the same numbers.
local Place = {}

Place.x, Place.z, Place.radius = -133, 50, 38
-- Turned so its open side faces the middle of the lobby floor.
Place.yaw = 99.4
-- Drawing tables in two staggered rows, close together like a quiz class, all facing the board.
-- `x`, `z` is the stool; the table stands in front of it.
Place.desks = table.freeze({
	{ x = -5.7, z = 10 },
	{ x = 5.7, z = 10 },
	{ x = -17, z = 10 },
	{ x = 17, z = 10 },
	{ x = -11.4, z = 20 },
	{ x = 11.4, z = 20 },
	{ x = -22.9, z = 20 },
	{ x = 22.9, z = 20 },
})
-- Nicknames for the three who fill empty desks. Each server picks its own. Roblox usernames have no Korean letters
-- and no spaces, so none of these can be anybody's, in either language.
Place.friends = table.freeze({
	"배고픈사람",
	"감튀도둑",
	"민초단장",
	"잠와죽겠음",
	"초코우유",
	"그림못그림",
	"한입만",
	"공부하기싫다",
	"떡볶이2인분",
	"엄마몰래겜중",
	"발로그림",
	"라면물올림",
})
-- What people can react with: laughing, crying, wondering. The number travels, never any text.
Place.faces = 3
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

-- How far a desk turns towards the middle of the board, in degrees.
function Place.turn(desk: number): number
	local spot = Place.desks[desk]
	return math.deg(math.atan2(-spot.x * 0.55, spot.z - Place.board.z))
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
-- For the usual field of view of 70 degrees.
-- Also returns how wide the board then looks, as a part of the screen.
function Place.camera(aspect: number, top: number, foot: number): (Vector3, Vector3, number)
	local b = Place.board
	local half = math.tan(math.rad(35))
	local free = math.max(0.3, 1 - top - foot)
	local far = math.max((b.h + 3) / (2 * half * free), (b.w + 4) / (2 * half * aspect))
	-- Level with the middle of the free part, the middle of the board.
	local lift = (top - foot) * half * far
	local x, z = Place.out(0, b.z + far)
	local fx, fz = Place.out(0, b.z)
	local y = 17
	local tilt = math.atan2(b.y - y, far) + math.atan2(lift, far)
	return Vector3.new(x, y, z), Vector3.new(fx, y + math.tan(tilt) * far, fz), (b.w + 3.4) / (2 * half * far * aspect)
end

-- Upright screens: from behind a desk at `seat` across, with the whole board above it and its middle at `middle` from
-- the top (0 to 1). The view opens up instead of moving out among the trees. The last value is that field of view.
function Place.upright(aspect: number, middle: number, seat: number?): (Vector3, Vector3, number)
	local b = Place.board
	local far, y = 58, 13.5
	-- A little to the side of whoever sits there, towards the middle.
	local side = seat or 0
	side -= math.clamp(side * 0.45, -2.6, 2.6)
	-- Turned to the middle of the board. `flat` is how far away that is over the floor.
	local flat = math.sqrt(far * far + side * side)
	local cosine, sine = far / flat, side / flat
	local half, tilt = 1, 0
	for _ = 1, 12 do
		tilt = math.atan2(b.y - y, flat) - math.atan((1 - 2 * middle) * half)
		-- Every corner of the board has to fit, the near side as well as the far one.
		local need = 0
		for _, x in ipairs({ -b.w / 2 - 0.5, b.w / 2 + 0.5 }) do
			for _, up in ipairs({ b.y - b.h / 2 - y, b.y + b.h / 2 - y }) do
				local dx = x - side
				local ahead = far * cosine - dx * sine
				local across = far * sine + dx * cosine
				local depth = ahead * math.cos(tilt) + up * math.sin(tilt)
				need = math.max(need, math.abs(across) / depth / aspect)
			end
		end
		half = need
	end
	-- With the board pushed up by a keyboard the desks are out of sight, and from the side it would take too wide a view.
	if half > 1.6 and math.abs(side) > 0.5 then
		return Place.upright(aspect, middle, side * 0.5)
	end
	local x, z = Place.out(side, b.z + far)
	local fx, fz = Place.out(0, b.z)
	return Vector3.new(x, y, z), Vector3.new(fx, y + math.tan(tilt) * flat, fz), math.deg(2 * math.atan(half))
end

return table.freeze(Place)
