--!strict
-- Where the shared quiz stands and which answer pad a spot belongs to. The server judges with the same numbers
-- that the client lights up, so what a player sees is what counts.
local Place = {}

Place.x, Place.z, Place.radius = -124, 54, 27
-- Turned so its open side faces the middle of the lobby floor.
Place.yaw = 101.8
Place.pads = table.freeze({
	{ x = -8.5, z = -3.5 },
	{ x = 8.5, z = -3.5 },
	{ x = -8.5, z = 10 },
	{ x = 8.5, z = 10 },
})
Place.reach = 5.8
Place.colors = table.freeze({ "FFC845", "5AA9F7", "B48CF2", "4FCFAE" })
Place.board = table.freeze({ z = -19, y = 15.6, w = 37.5, h = 25 })
-- Where the shortcut from the lobby puts people: just inside, facing the board.
Place.door = table.freeze({ x = 0, z = 20 })
-- The picture is sent to people this close to the middle, and to nobody else.
Place.near = 75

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

-- The answer somebody stands on, or zero between the pads.
function Place.pad(x: number, z: number): number
	local lx, lz = Place.within(x, z)
	for i, pad in ipairs(Place.pads) do
		if (lx - pad.x) ^ 2 + (lz - pad.z) ^ 2 <= Place.reach ^ 2 then
			return i
		end
	end
	return 0
end

return table.freeze(Place)
