--!strict
-- Shapes that every sculpted costume shares. Positions follow the notes in Showpieces.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Kit = {}
local V, C, V2 = Vector3.new, CFrame.new, Vector2.new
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

local ink = "2B2140"

-- A tube of one width.
function Kit.flat(wide: number): (number, number) -> number
	return function()
		return wide
	end
end

-- A cartoon eye that looks along -Z of `at`. `look` moves the pupil.
function Kit.eye(set: any, at: CFrame, wide: number, look: Vector2?)
	local to = look or V2(0, 0)
	Sculpt.ball(set.wet, at, V(wide, wide * 1.12, wide * 0.62), "FFFFFF", 14)
	Sculpt.ball(
		set.wet,
		at * C(to.X * wide, to.Y * wide, -wide * 0.24),
		V(wide * 0.5, wide * 0.62, wide * 0.24),
		ink,
		10
	)
	Sculpt.ball(
		set.glow,
		at * C((to.X + 0.09) * wide, (to.Y + 0.14) * wide, -wide * 0.345),
		V(0.17, 0.19, 0.08) * wide,
		"FFFFFF",
		6
	)
end

-- Like Sculpt.puff, but domed like a sweet instead of pointed, so light runs over it smoothly.
function Kit.plump(clay: any, at: CFrame, outline: { Vector2 }, thick: number, low: string, high: string)
	local n = #outline
	local middle = V2(0, 0)
	for _, p in ipairs(outline) do
		middle += p / n
	end
	for side = -1, 1, 2 do
		Sculpt.sheet(clay, n, 3, 0.01, function(u, v)
			local p = outline[math.floor(u * n + 0.5) % n + 1]
			local q = middle:Lerp(p, 1 - v * 0.98)
			return at * V(q.X, q.Y, side * thick / 2 * sin(v * pi / 2) ^ 0.7)
		end, { low, high, high })
	end
end

-- A painter's beret that sits on `at`.
function Kit.beret(set: any, at: CFrame, wide: number, dark: string, light: string)
	Sculpt.lathe(set.matte, at, {
		{ -0.06 * wide, 0.28 * wide },
		{ 0, 0.42 * wide },
		{ 0.08 * wide, 0.52 * wide },
		{ 0.18 * wide, 0.5 * wide },
		{ 0.27 * wide, 0.34 * wide },
		{ 0.31 * wide, 0.01 },
	}, 18, { dark, light, light })
	Sculpt.tube(
		set.matte,
		{ at * V(0, 0.28 * wide, 0), at * V(0.02 * wide, 0.37 * wide, 0), at * V(0.08 * wide, 0.44 * wide, 0) },
		Kit.flat(0.035 * wide),
		6,
		dark
	)
end

-- A brush along +Y of `at`: handle, ferrule and a loaded tip.
function Kit.brush(set: any, at: CFrame, long: number, wide: number, wood: { string }, paint: string)
	Sculpt.lathe(set.wet, at, {
		{ 0, wide * 0.1 },
		{ long * 0.12, wide * 0.3 },
		{ long * 0.4, wide * 0.2 },
		{ long * 0.64, wide * 0.3 },
	}, 9, wood)
	Sculpt.lathe(set.metal, at, {
		{ long * 0.63, wide * 0.32 },
		{ long * 0.66, wide * 0.38 },
		{ long * 0.69, wide * 0.33 },
		{ long * 0.76, wide * 0.42 },
	}, 10, { "D98A1F", "FFE9A0", "FFC845" })
	Sculpt.lathe(set.glow, at, {
		{ long * 0.75, wide * 0.38 },
		{ long * 0.83, wide * 0.56 },
		{ long * 0.9, wide * 0.44 },
		{ long * 0.96, wide * 0.18 },
		{ long, 0.01 },
	}, 10, { paint, paint, paint, "FFFFFF" })
end

return Kit
