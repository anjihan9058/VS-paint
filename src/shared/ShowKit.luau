--!strict
-- Shapes that every sculpted costume shares. Positions follow the notes in Showpieces.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Kit = {}
local V, C = Vector3.new, CFrame.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local mix = Sculpt.mix

export type Piece = {
	host: string,
	material: string,
	clay: Sculpt.Clay,
	pivot: Vector3?,
	motion: string?,
	side: number?,
	alpha: number?,
	-- Below this height the piece grows with the wearer's legs.
	waist: number?,
}
export type Ribbon = { motion: string, side: number, a: Vector3, b: Vector3, tones: { string }, life: number }
export type Spark = {
	host: string,
	at: Vector3,
	look: string,
	tones: { string },
	rate: number,
	size: number,
	life: number,
	speed: number,
	box: Vector3?,
	rise: number?,
	locked: boolean?,
}

Kit.rainbow = { "FF4D5E", "FF8A2B", "FFD02E", "3FD27F", "2FB4FF", "7A5CFF", "FF5FB0" }

function Kit.turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

-- A frame at `spot` whose +Y points along `way`.
function Kit.aim(spot: Vector3, way: Vector3, face: Vector3?): CFrame
	local up = way.Unit
	local front = face or V(0, 0, 1)
	if math.abs(up:Dot(front)) > 0.95 then
		front = V(0, 1, 0)
	end
	local right = up:Cross(front).Unit
	return CFrame.fromMatrix(spot, right, up, right:Cross(up))
end

-- Collects clay by place and material. Each pair becomes one mesh, so a costume costs few draw calls.
function Kit.studio()
	local pieces: { Piece } = {}
	local self = { pieces = pieces }
	function self.on(host: string, motion: string?, pivot: Vector3?, side: number?, waist: number?): any
		local made: { [string]: Sculpt.Clay } = {}
		return setmetatable({}, {
			__index = function(_, material: string)
				local clay = made[material]
				if not clay then
					clay = Sculpt.new()
					made[material] = clay
					table.insert(pieces, {
						host = host,
						material = material,
						clay = clay,
						motion = motion,
						pivot = pivot,
						side = side,
						waist = waist,
						alpha = if material == "glass" then 0.35 else nil,
					})
				end
				return clay
			end,
		})
	end
	return self
end

-- Shared shapes -------------------------------------------------------------------------------------

function Kit.ring(
	clay: any,
	at: CFrame,
	reach: number,
	thick: number,
	paint: Sculpt.Paint,
	squash: number?,
	steps: number?
)
	local path = {}
	local n = steps or 24
	for i = 0, n do
		local a = i / n * pi * 2
		path[i + 1] = at * V(sin(a) * reach, 0, -cos(a) * reach * (squash or 1))
	end
	Sculpt.tube(clay, path, function()
		return thick
	end, 6, paint)
end

function Kit.taper(wide: number, tip: number?): (number, number) -> number
	return function(t)
		return wide * (1 - t) + (tip or 0.01)
	end
end

function Kit.cone(clay: any, at: CFrame, long: number, wide: number, paint: Sculpt.Paint, sides: number?)
	Sculpt.lathe(
		clay,
		at,
		{ { 0, wide * 0.5 }, { long * 0.35, wide * 0.42 }, { long * 0.75, wide * 0.18 }, { long, 0.01 } },
		sides or 7,
		paint
	)
end

function Kit.drop(clay: any, at: CFrame, long: number, wide: number, paint: Sculpt.Paint)
	Sculpt.lathe(clay, at, {
		{ -long * 0.5, 0.01 },
		{ -long * 0.42, wide * 0.3 },
		{ -long * 0.22, wide * 0.5 },
		{ long * 0.02, wide * 0.36 },
		{ long * 0.3, wide * 0.12 },
		{ long * 0.5, 0.01 },
	}, 8, paint)
end

-- One quill: narrow at the root, full in the middle, bent backwards, with a bright rim.
function Kit.feather(clay: any, at: CFrame, long: number, wide: number, stops: { string }, rim: string, bend: number)
	local edge = Color3.fromHex(rim)
	Sculpt.sheet(clay, 4, 7, 0.07, function(u, v)
		local across = (u - 0.5) * wide * (sin(pi * math.clamp(v, 0.03, 0.985) ^ 0.8) ^ 0.7)
		local out = -bend * v * v * long
		return at * V(across + out * 0.35, v * long, math.abs(u - 0.5) * wide * 0.32 - bend * v * v * long * 0.5)
	end, function(v, u)
		local tone = mix(stops, v)
		return tone:Lerp(edge, math.clamp(math.abs(u - 0.5) * 2 - 0.35, 0, 1) * 0.75)
	end)
end

-- Sleeves, trousers and boots are cut once for a limb one stud wide, then stretched to the wearer.
-- "arm" and "leg" cover both halves of a jointed limb, so they stay plain and straight. Trimmings go
-- on "cuff" and "shin", the lower halves.
function Kit.limb(clay: any, paint: Sculpt.Paint, puff: number?, low: number?)
	local more = puff or 0
	local foot = low or 0.5
	Sculpt.lathe(clay, C(), {
		{ 0.56, foot - 0.06 },
		{ 0.5, 0.49 + more * 0.5 },
		{ 0.15, 0.5 + more },
		{ -0.2, 0.49 + more * 0.7 },
		{ -0.5, foot },
		{ -0.56, foot - 0.06 },
	}, 14, paint)
end

function Kit.star(clay: any, at: CFrame, wide: number, tone: string?)
	Sculpt.puff(clay, at, Sculpt.star(5, wide, 0.48), wide * 0.36, tone or "FFC52E", "FFF6C4")
end

function Kit.twinkle(clay: any, at: CFrame, wide: number, tone: string?)
	Sculpt.puff(clay, at, Sculpt.star(4, wide, 0.22), wide * 0.2, tone or "BFF6FF", "FFFFFF")
end

return Kit
