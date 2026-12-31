--!strict
-- The funny costumes, back pieces and auras. Same rules and measurements as Showpieces.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Kit = require(if script then script.Parent.ShowKit else "./ShowKit")
local Fun = {}
local V, C, V2 = Vector3.new, CFrame.new, Vector2.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local mix = Sculpt.mix

type Piece = Kit.Piece

local rainbow, turn, aim, studio = Kit.rainbow, Kit.turn, Kit.aim, Kit.studio
local ring, cone, drop, limb, star = Kit.ring, Kit.cone, Kit.drop, Kit.limb, Kit.star

local ink = "2B2140"

local function flat(wide: number): (number, number) -> number
	return function()
		return wide
	end
end

-- A cartoon eye that looks along -Z of `at`. `look` moves the pupil.
local function eye(set: any, at: CFrame, wide: number, look: Vector2?)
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
local function plump(clay: any, at: CFrame, outline: { Vector2 }, thick: number, low: string, high: string)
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
local function beret(set: any, at: CFrame, wide: number, dark: string, light: string)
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
		flat(0.035 * wide),
		6,
		dark
	)
end

-- A brush along +Y of `at`: handle, ferrule and a loaded tip.
local function brush(set: any, at: CFrame, long: number, wide: number, wood: { string }, paint: string)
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

-- Rubber duck ---------------------------------------------------------------------------------------

local lemon = { "FFB81F", "FFD21F", "FFE75A" }
local orange = { "E8590C", "FF8A1F", "FFA83D" }

-- A duckling that looks along -Z of `at`, about one stud tall at `size` 1.
local function duckling(set: any, at: CFrame, size: number, tones: { string }, plain: boolean?)
	local sides = if plain then 10 else 14
	Sculpt.ball(set.wet, at * C(0, 0.3 * size, 0.06 * size), V(0.72, 0.56, 0.9) * size, tones, sides)
	Sculpt.ball(set.wet, at * C(0, 0.78 * size, -0.2 * size), V(0.56, 0.54, 0.54) * size, tones, sides)
	cone(set.wet, at * C(0, 0.4 * size, 0.38 * size) * turn(48, 0, 0), 0.34 * size, 0.34 * size, tones, 7)
	Sculpt.ball(
		set.wet,
		at * C(0, 0.72 * size, -0.52 * size) * turn(8, 0, 0),
		V(0.34, 0.1, 0.3) * size,
		{ "FF7A1F", "FFA83D" },
		8
	)
	for side = -1, 1, 2 do
		Sculpt.ball(
			set.wet,
			at * C(side * 0.35 * size, 0.36 * size, 0.1 * size) * turn(14, 0, side * 12),
			V(0.14, 0.32, 0.5) * size,
			{ tones[1], tones[1], tones[2] },
			8
		)
		Sculpt.ball(set.wet, at * C(side * 0.16 * size, 0.88 * size, -0.43 * size), V(0.11, 0.14, 0.08) * size, ink, 7)
	end
end

local function duckOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- One big round head with a window for the wearer's face.
	local function hood(u: number, v: number): Vector3
		local open = 48 * (1 - math.min(1, v / 0.72) ^ 5)
		local a = rad(open + u * (360 - open * 2))
		local b = -0.85 + v * (pi / 2 + 0.85)
		local r = 1.18 * cos(b) ^ 0.9
		return V(sin(a) * r, 0.2 + sin(b) * 1.36, -cos(a) * r + 0.12)
	end
	Sculpt.sheet(head.wet, 28, 16, 0.12, hood, lemon, "F09A12")
	local rim = {}
	for i = 0, 9 do
		rim[i + 1] = hood(0, i / 9 * 0.71)
	end
	for i = 9, 0, -1 do
		table.insert(rim, hood(1, i / 9 * 0.71))
	end
	Sculpt.tube(head.wet, rim, flat(0.1), 7, "FFC21F")
	-- The bill works as a cap: two lips, a smile and nostrils.
	for lip = 1, 0, -1 do
		local wide = 0.8 - lip * 0.12
		local low = lip * 0.24
		Sculpt.tube(
			head.wet,
			Sculpt.curve({
				V(0, 0.84 - low, -0.6),
				V(0, 0.8 - low, -1.1),
				V(0, 0.74 - low * 1.1, -1.55),
				V(0, 0.82 - low * 1.5, -2.0 + lip * 0.16),
			}, 14),
			function(t)
				return wide
					* (0.72 + 0.28 * sin(t * pi * 0.75))
					* math.max(0.02, 1 - math.max(0, (t - 0.55) / 0.45) ^ 2.6) ^ 0.5
			end,
			18,
			if lip == 0 then { "FF7A1F", "FF8A1F", "FFA02E", "FFB347" } else { "B23A08", "D9540F" },
			if lip == 0 then 0.24 else 0.16,
			V(0, 1, 0)
		)
	end
	for side = -1, 1, 2 do
		Sculpt.ball(head.wet, C(side * 0.19, 1.0, -1.2), V(0.09, 0.06, 0.16), "B23A08", 7)
		-- The eyes point in two directions.
		eye(
			head,
			C(side * 0.5, 1.3, -0.68) * turn(20, side * -26, 0),
			0.56,
			if side == 1 then V2(-0.12, 0.08) else V2(-0.06, -0.12)
		)
		Sculpt.ball(head.matte, C(side * 0.98, 0.56, -0.56) * turn(0, side * -58, 0), V(0.36, 0.24, 0.08), "FF8A5A", 10)
	end
	beret(head, C(0.28, 1.5, 0.12) * turn(4, 0, -16), 1.5, "B3183F", "FF4D5E")
	Sculpt.tube(
		head.wet,
		Sculpt.curve({ V(-0.35, 1.4, 0.1), V(-0.5, 1.85, 0.02), V(-0.75, 2.02, -0.16) }, 7),
		Kit.taper(0.13),
		7,
		lemon
	)

	-- A plump belly.
	Sculpt.lathe(
		body.wet,
		C(),
		{
			{ 1.04, 0.44 },
			{ 0.92, 0.82, 0.72 },
			{ 0.66, 1.1, 0.68 },
			{ 0.3, 1.2, 0.74 },
			{ -0.1, 1.24, 0.8 },
			{ -0.5, 1.22, 0.82 },
			{ -0.9, 1.12, 0.8 },
			{ -1.2, 0.86, 0.76 },
			{ -1.34, 0.5, 0.76 },
		},
		24,
		function(t, a)
			local front = math.max(0, cos(a * pi * 2)) ^ 3
			return mix({ "FFDF3F", "FFD21F", "FFB21F" }, t):Lerp(Color3.fromHex("FFF3A8"), front * 0.45)
		end
	)
	-- A swim ring for somebody who already floats. It has its own duck.
	local float = set.on("torso", "sway", V(0, -0.5, 0), 1)
	local hoop = {}
	-- Two points sit close together at every seam, so the stripes stay sharp.
	for i = 0, 47 do
		local a = (i // 4 + ({ 0.01, 0.34, 0.67, 0.99 })[i % 4 + 1]) / 12 * pi * 2
		hoop[i + 1] = V(sin(a) * 1.55, -0.62 + cos(a) * 0.06, -cos(a) * 1.28)
	end
	Sculpt.tube(float.wet, hoop, flat(0.42), 12, function(t)
		return Color3.fromHex(if math.floor(t * 47 + 0.5) // 4 % 2 == 0 then "FFFFFF" else "FF4D6A")
	end)
	duckling(float, C(0, -0.5, -1.72), 0.92, { "FFC21F", "FFE04A", "FFF08A" })
	beret(float, C(-0.05, 0.42, -1.86) * turn(0, 0, 12), 0.5, "1F5FC9", "3FA4FF")
	for side = -1, 1, 2 do
		Sculpt.ball(
			body.wet,
			C(side * 1.2, 0.72, 0) * turn(0, 0, side * -26),
			V(1.06, 0.76, 1.24),
			{ "FFB21F", "FFE04A" },
			14
		)
	end
	-- A tail that points up and wags.
	local tail = set.on("torso", "wag", V(0, -0.6, 1), 1)
	for i = -1, 1 do
		Sculpt.tube(
			tail.wet,
			Sculpt.curve(
				{ V(i * 0.18, -0.7, 0.9), V(i * 0.32, -0.45, 1.75), V(i * 0.46, 0.1 - math.abs(i) * 0.16, 2.25) },
				8
			),
			function(t)
				return 0.4 * (1 - t) ^ 0.7 + 0.02
			end,
			9,
			lemon
		)
	end

	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.wet, { "FFD92E", "FFC21F" })
	limb(leg.wet, { "FF9A2E", "FF7A1F" })
	-- Stubby wings: three fat feathers on the outside of each forearm.
	for i = 0, 2 do
		Sculpt.ball(
			cuff.wet,
			C(0, 0.12 - i * 0.26, 0.3 + i * 0.1) * turn(-34, 0, 0),
			V(1.16 - i * 0.12, 0.42, 1.0),
			{ "FFA81F", "FFE04A" },
			12
		)
	end
	Sculpt.ball(hand.wet, C(0, 0.05, 0), V(1.1, 1.6, 1.12), { "FFC21F", "FFE75A" }, 12)
	-- Rubber boots, webbed like the real thing.
	Sculpt.lathe(shin.wet, C(), {
		{ 0.12, 0.5 },
		{ 0.16, 0.6 },
		{ 0.08, 0.62 },
		{ 0, 0.57 },
		{ -0.3, 0.54 },
		{ -0.56, 0.58 },
	}, 16, { "BFEFFF", "7CD0FF", "2F9CF0", "1F78E0", "1C5FC9" })
	for i = -1, 1 do
		Sculpt.ball(
			foot.wet,
			C(i * 0.34, -0.02, -0.5) * turn(0, i * -20, 0),
			V(0.56, 0.96, 1.36 - math.abs(i) * 0.16),
			{ "1C5FC9", "2F8CF0", "7CD0FF" },
			12
		)
	end
	Sculpt.ball(foot.wet, C(0, 0.14, 0), V(1.2, 1.5, 1.2), { "1C5FC9", "2F8CF0" }, 12)
	Sculpt.ball(foot.wet, C(0, -0.34, -0.3), V(1.42, 0.36, 1.66), "FFD21F", 14)
	return set.pieces
end

-- Octopus painter -----------------------------------------------------------------------------------

local plum = { "FF9AD0", "F0509E", "B02FA8", "6A2BC0" }

-- One arm of the octopus. Suckers run along the side that `under` points to.
local function tentacle(set: any, path: { Vector3 }, wide: number, tones: { string }, suckers: number, under: Vector3)
	local n = #path
	local function reach(t: number): number
		return wide * (1 - t) ^ 0.8 + wide * 0.13
	end
	Sculpt.tube(set.wet, path, reach, 9, tones)
	for i = 1, suckers do
		local t = (i - 0.4) / suckers * 0.92
		local k = math.clamp(math.floor(t * (n - 1)) + 1, 2, n - 1)
		local way = (path[k + 1] - path[k - 1]).Unit
		local out = under - way * under:Dot(way)
		if out.Magnitude > 0.05 then
			out = out.Unit
			local size = reach(t) * 0.86
			local at = aim(path[k] + out * reach(t) * 0.9, out)
			Sculpt.lathe(
				set.wet,
				at,
				{ { -size * 0.2, size * 0.5 }, { size * 0.14, size * 0.42 }, { 0, size * 0.18 }, { -0.01, 0.01 } },
				7,
				{ "FFC2DC", "FFF0F6", "E07AB4", "C9559A" }
			)
		end
	end
end

local function octopusOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- A huge soft head that leans back.
	Sculpt.lathe(
		head.wet,
		C(0, 0.4, 0.1) * turn(9, 0, 0),
		{
			{ -0.1, 0.6 },
			{ 0, 1.0 },
			{ 0.16, 1.13 },
			{ 0.42, 1.08 },
			{ 0.8, 1.2 },
			{ 1.25, 1.42 },
			{ 1.7, 1.46 },
			{ 2.1, 1.28 },
			{ 2.42, 0.9 },
			{ 2.58, 0.44 },
			{ 2.62, 0.01 },
		},
		26,
		function(t, a)
			local spot = sin(a * pi * 10 + t * 5) * sin(t * 17 + 1)
			return mix(plum, t * 0.95):Lerp(Color3.fromHex("FFD0EA"), math.clamp(spot - 0.55, 0, 1) * 1.1)
		end
	)
	beret(head, C(-0.5, 2.68, 0.32) * turn(10, 0, 24), 1.7, "1C1257", "3F3BD0")
	for side = -1, 1, 2 do
		eye(
			head,
			C(side * 0.52, 1.3, -1.02) * turn(-6, side * -18, 0),
			0.76,
			if side == 1 then V2(-0.1, -0.06) else V2(0.1, -0.06)
		)
		-- Half-shut lids: bored, but gifted.
		Sculpt.ball(
			head.wet,
			C(side * 0.52, 1.58, -1.04) * turn(10, side * -18, side * -12),
			V(0.88, 0.42, 0.66),
			{ "B02FA8", "F0509E" },
			12
		)
		-- A waxed moustache.
		Sculpt.tube(
			head.matte,
			Sculpt.curve({
				V(0, 0.76, -1.2),
				V(side * 0.36, 0.64, -1.3),
				V(side * 0.8, 0.66, -1.18),
				V(side * 1.12, 0.9, -1.0),
				V(side * 1.06, 1.14, -0.98),
				V(side * 0.9, 1.08, -1.04),
			}, 16),
			function(t)
				return 0.13 * (1 - t) ^ 0.6 * (0.55 + sin(math.min(1, t * 2.4) * pi / 2) * 0.6) + 0.025
			end,
			8,
			{ "3A1838", "1E0C2B" }
		)
	end
	-- Short arms hang around the neck like hair.
	for i = 0, 6 do
		local a = rad(62 + i * 236 / 6)
		local function at(r: number, y: number, more: number): Vector3
			return V(sin(a + more) * r, y, -cos(a + more) * r + 0.1)
		end
		local bend = if i % 2 == 0 then 0.24 else -0.24
		tentacle(
			head,
			Sculpt.curve({
				at(0.86, 0.5, 0),
				at(1.12, -0.1, 0),
				at(1.12, -0.7, 0),
				at(1.42, -1.1, bend),
				at(1.7, -0.86, bend * 1.6),
			}, 14),
			0.27,
			{ "F0509E", "FF7AB8", "FFC2DC" },
			0,
			V(0, 0, 0)
		)
	end

	-- A sailor-striped smock with paint on it.
	Sculpt.lathe(
		body.matte,
		C(),
		{
			{ 1.05, 0.42 },
			{ 0.94, 0.74, 0.7 },
			{ 0.76, 1.08, 0.62 },
			{ 0.5, 1.13, 0.62 },
			{ 0.49, 1.13, 0.62 },
			{ 0.24, 1.1, 0.62 },
			{ 0.23, 1.1, 0.62 },
			{ -0.02, 1.06, 0.62 },
			{ -0.03, 1.06, 0.62 },
			{ -0.28, 1.02, 0.64 },
			{ -0.29, 1.02, 0.64 },
			{ -0.54, 0.99, 0.66 },
			{ -0.55, 0.99, 0.66 },
			{ -0.8, 0.98, 0.68 },
		},
		22,
		function(t)
			return Color3.fromHex(if math.floor(t * 13 + 0.5) // 2 % 2 == 0 then "2A2F8F" else "FFF6E6")
		end
	)
	-- A red scarf in a bow, and a palette worn as a medal.
	ring(body.matte, C(0, 0.92, 0), 0.74, 0.14, { "FF4D5E", "C41F42", "FF4D5E" }, 0.8, 20)
	for side = -1, 1, 2 do
		Sculpt.ball(
			body.matte,
			C(side * 0.34, 0.72, -0.74) * turn(0, 0, side * 24),
			V(0.66, 0.34, 0.26),
			{ "C41F42", "FF6A6A" },
			10
		)
	end
	Sculpt.ball(body.matte, C(0, 0.72, -0.8), V(0.26, 0.28, 0.26), "FF6A6A", 9)
	Sculpt.lathe(
		body.wet,
		C(0, 0.02, -0.76) * turn(-90, 0, 0),
		{ { -0.06, 0.4 }, { 0.04, 0.44 }, { 0.09, 0.38 }, { 0.09, 0.01 } },
		18,
		{ "9A5A22", "E9B878", "F6CFA0" }
	)
	for i = 0, 4 do
		local a = rad(-60 + i * 62)
		Sculpt.ball(body.glow, C(sin(a) * 0.26, 0.02 + cos(a) * 0.26, -0.87), V(0.17, 0.17, 0.1), rainbow[i + 1], 8)
	end
	ring(body.wet, C(0, -0.78, 0), 1.0, 0.15, { "B02FA8", "F0509E", "B02FA8" }, 0.72)
	-- Eight arms make the skirt. Each one curls its own way.
	local coat = set.on("torso", nil, nil, nil, -0.7)
	for i = 0, 7 do
		local a = rad(22.5 + i * 45)
		local curl = if i % 2 == 0 then 1 else -1
		local far = 1.7 + (i * 3 % 4) * 0.12
		local function at(r: number, y: number, more: number): Vector3
			return V(sin(a + more) * r, y, -cos(a + more) * r * 0.92)
		end
		tentacle(
			coat,
			Sculpt.curve({
				at(0.72, -0.66, 0),
				at(1.12, -1.2, 0),
				at(1.36, -1.9, 0.05 * curl),
				at(far, -2.5, 0.16 * curl),
				at(far + 0.45, -2.62, 0.34 * curl),
				at(far + 0.72, -2.3, 0.5 * curl),
				at(far + 0.52, -1.96, 0.56 * curl),
				at(far + 0.28, -2.12, 0.5 * curl),
			}, 24),
			0.44,
			{ "8A2BC0", "D03FA8", "FF6AAE", "FFB0D6" },
			7,
			V(sin(a), -0.4, -cos(a))
		)
	end
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	Sculpt.lathe(
		arm.matte,
		C(),
		{
			{ 0.56, 0.44 },
			{ 0.5, 0.5 },
			{ 0.26, 0.51 },
			{ 0.25, 0.51 },
			{ 0.01, 0.51 },
			{ 0, 0.51 },
			{ -0.24, 0.5 },
			{ -0.25, 0.5 },
			{ -0.5, 0.5 },
			{ -0.56, 0.44 },
		},
		14,
		function(t)
			return Color3.fromHex(if (math.floor(t * 9 + 0.5) + 1) // 2 % 2 == 0 then "FFF6E6" else "2A2F8F")
		end
	)
	limb(leg.matte, { "4A2B9A", "2B1C6A" }, 0.02)
	ring(cuff.wet, C(0, -0.34, 0), 0.5, 0.15, { "F0509E", "FF9AD0", "F0509E" }, 1, 16)
	Sculpt.ball(hand.wet, C(0, 0.05, 0), V(1.08, 1.6, 1.1), { "F0509E", "FF9AD0" }, 12)
	-- One paint splash on each trouser leg.
	Sculpt.ball(shin.wet, C(0.1, 0.05, -0.46), V(0.42, 0.3, 0.12), "FFD02E", 9)
	Sculpt.ball(shin.wet, C(-0.22, -0.2, -0.47), V(0.24, 0.17, 0.1), "3FD27F", 8)
	Sculpt.ball(foot.wet, C(0, 0.02, -0.22), V(1.24, 1.7, 1.7), { "6A2BC0", "F0509E", "FF9AD0" }, 12)
	return set.pieces
end

-- Six more arms at the back, and all of them are busy.
local function brushArms(): { Piece }
	local set = studio()
	local pack = set.on("back")
	Sculpt.ball(pack.wet, C(0, 0.1, 0.26), V(1.3, 1.5, 0.8), { "6A2BC0", "D03FA8", "FF8AC4" }, 14)
	for side = -1, 1, 2 do
		for i = 0, 2 do
			local root = V(side * 0.3, 0.45 - i * 0.45, 0.4)
			local limbSet = set.on("back", "hover", root, if i == 1 then -side else side)
			local tip = V(side * (2.5 + (if i == 1 then 1.15 else i * 0.2)), 3.7 - i * 2.0, 0.5)
			local path = Sculpt.curve({
				root,
				V(side * 1.1, 0.1 - i * 0.55, 1.05),
				V(side * (2.1 + (if i == 1 then 0.5 else 0)), 0.75 - i * 0.95, 1.1),
				V(side * (2.75 + (if i == 1 then 0.85 else 0)), 2.1 - i * 1.4, 0.75),
				tip,
				tip + V(side * -0.42, 0.42, -0.12),
				tip + V(side * -0.72, 0.1, -0.24),
				tip + V(side * -0.4, -0.14, -0.3),
			}, 30)
			tentacle(limbSet, path, 0.38, { "6A2BC0", "B02FA8", "F0509E", "FF9AD0" }, 10, V(side * -0.5, 0.7, -0.6))
			local hold = C(tip + V(side * -0.34, 0.12, -0.42))
			local slot = i * 2 + (if side == 1 then 1 else 2)
			if slot == 1 then
				brush(limbSet, hold * turn(-8, 0, -24) * C(0, -1.2, 0), 3.3, 0.62, { "2F7BE0", "7CC4FF" }, "FF3F6A")
			elseif slot == 2 then
				-- A fat pencil.
				local at = hold * turn(-8, 0, 24) * C(0, -1.1, 0)
				local first = #limbSet.wet.tris + 1
				Sculpt.lathe(limbSet.wet, at, { { 0.4, 0.27 }, { 2.3, 0.27 } }, 6, function(_, a)
					return Color3.fromHex(if math.floor(a * 6 + 0.5) % 2 == 0 then "FFD02E" else "FFB01F")
				end)
				Sculpt.facet(limbSet.wet, first)
				Sculpt.lathe(limbSet.matte, at, { { 2.3, 0.27 }, { 2.8, 0.09 } }, 6, { "FFE3B8", "F6C98A" })
				Sculpt.lathe(limbSet.wet, at, { { 2.78, 0.095 }, { 3, 0.01 } }, 6, ink)
				Sculpt.lathe(limbSet.metal, at, { { 0.2, 0.29 }, { 0.42, 0.29 } }, 10, "E9EEF8")
				Sculpt.ball(limbSet.matte, at * C(0, 0.12, 0), V(0.54, 0.5, 0.54), { "FF7AA0", "FFB0C8" }, 10)
			elseif slot == 3 then
				-- A palette.
				local at = hold * C(0, 0.25, -0.1) * turn(-76, 0, 0)
				Sculpt.lathe(
					limbSet.wet,
					at,
					{ { -0.07, 0.86, 0.8 }, { 0.02, 0.92, 0.8 }, { 0.08, 0.86, 0.8 }, { 0.08, 0.01, 0.8 } },
					22,
					{ "9A5A22", "E9B878", "F6CFA0" }
				)
				for k = 0, 5 do
					local a = rad(-120 + k * 46)
					Sculpt.ball(
						limbSet.glow,
						at * C(sin(a) * 0.58, 0.12, -cos(a) * 0.46),
						V(0.32, 0.18, 0.32),
						rainbow[k + 1],
						9
					)
				end
			elseif slot == 4 then
				-- A roller that still drips.
				local at = hold * turn(0, 0, 14)
				Sculpt.tube(limbSet.metal, {
					at * V(0, -0.2, 0),
					at * V(0, 0.55, 0),
					at * V(-0.62, 0.62, 0),
					at * V(-0.62, 1.05, 0),
				}, flat(0.06), 6, "E9EEF8")
				Sculpt.tube(limbSet.wet, { at * V(0, -0.95, 0), at * V(0, -0.1, 0) }, flat(0.15), 9, "FF5A5F")
				Sculpt.tube(limbSet.wet, {
					at * V(-0.68, 1.05, 0),
					at * V(-0.6, 1.05, 0),
					at * V(0.6, 1.05, 0),
					at * V(0.68, 1.05, 0),
				}, function(t)
					return if t < 0.01 or t > 0.99 then 0.26 else 0.33
				end, 12, { "1FB57A", "4FE3A0", "1FB57A" })
				for k = 0, 2 do
					drop(limbSet.glow, at * C(-0.4 + k * 0.4, 0.55 - k % 2 * 0.2, 0), 0.42, 0.2, "3FD27F")
				end
			elseif slot == 5 then
				-- A dripping paint can.
				local at = hold * C(0, -0.05, -0.1) * turn(0, 0, -16)
				Sculpt.lathe(limbSet.metal, at, {
					{ -0.62, 0.44 },
					{ -0.56, 0.49 },
					{ -0.5, 0.45 },
					{ 0.42, 0.45 },
					{ 0.48, 0.5 },
					{ 0.54, 0.46 },
				}, 16, { "AEB8D0", "F2F6FF", "C6D0E6" })
				Sculpt.lathe(limbSet.wet, at, { { -0.34, 0.47 }, { 0.26, 0.47 } }, 16, { "2FB4FF", "7CD4FF" })
				Sculpt.ball(limbSet.glow, at * C(0, 0.52, 0), V(0.86, 0.26, 0.86), "2F9CFF", 12)
				for k = 0, 2 do
					drop(limbSet.glow, at * C(-0.24 + k * 0.24, 0.24 - k % 2 * 0.16, -0.47), 0.66, 0.24, "2F9CFF")
				end
			else
				brush(limbSet, hold * turn(-8, 0, 40) * C(0, -1, 0), 2.8, 0.62, { "D03F5A", "FF9AA8" }, "FFC21F")
			end
		end
	end
	return set.pieces
end

-- Dessert fairy -------------------------------------------------------------------------------------

local cream = { "F5BDD0", "FFE9F0", "FFF4F6" }
local berry = { "FF9AC0", "FF5F9A", "E8407E" }
local candies = { "FF4D6A", "FFC23A", "3FD69A", "3FA8FF", "A06BFF" }

-- A strawberry that hangs point down.
local function strawberry(set: any, at: CFrame, wide: number)
	Sculpt.lathe(
		set.wet,
		at,
		{
			{ -0.62 * wide, 0.01 },
			{ -0.48 * wide, 0.2 * wide },
			{ -0.1 * wide, 0.42 * wide },
			{ 0.22 * wide, 0.46 * wide },
			{ 0.4 * wide, 0.3 * wide },
			{ 0.44 * wide, 0.01 },
		},
		10,
		function(t, a)
			local seed = (math.floor(t * 5 + 0.5) + math.floor(a * 10 + 0.5)) % 2 == 0
			return Color3.fromHex(if seed then "FF3F55" else "E0243F")
		end
	)
	for i = 0, 4 do
		cone(set.matte, at * C(0, 0.4 * wide, 0) * turn(0, i * 72, 0) * turn(-74, 0, 0), 0.5 * wide, 0.26 * wide, {
			"2FA84F",
			"7CE08A",
		}, 5)
	end
end

local function sprinkle(set: any, at: CFrame, size: number, i: number)
	Sculpt.tube(set.wet, { at * V(0, -size, 0), at * V(0, size, 0) }, flat(size * 0.36), 6, candies[i % 5 + 1])
end

local function dessertOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- Somebody dropped an ice cream here. It melts over the hair and has its own opinion about it.
	Sculpt.lathe(
		head.wet,
		C(0, 0.1, 0.06),
		{
			{ -0.36, 0.9 },
			{ -0.28, 1.0 },
			{ -0.14, 1.03 },
			{ 0.05, 1.02 },
			{ 0.4, 1.1 },
			{ 0.8, 1.13 },
			{ 1.2, 0.98 },
			{ 1.5, 0.7 },
			{ 1.7, 0.3 },
			{ 1.74, 0.01 },
		},
		42,
		{ "FF5F9F", "FF9CC6", "FFB8D6", "FFD0E4" },
		function(t, a)
			local low = (1 - math.min(1, t / 0.4)) ^ 1.3
			-- Long drips at the back and the sides, none over the face.
			local face = math.max(0, cos(a)) ^ 1.2
			local run = (0.5 + 0.5 * sin(a * 7 + 0.6)) ^ 2
			return 1 + run * low * 0.1 - low * 0.02,
				low * (0.42 + face * 0.7 - run * (1 - face) * (0.95 + 0.25 * sin(a * 3)))
		end
	)
	ring(head.wet, C(0, 0.62, 0.06), 1.12, 0.1, { "FFC2DC", "FFE3EE", "FFC2DC" }, 1, 26)
	-- The cone is a hat now.
	local tilt = C(0.16, 1.5, 0.14) * turn(6, 0, -14)
	Sculpt.lathe(head.matte, tilt, {
		{ -0.12, 0.8 },
		{ 0, 0.94 },
		{ 0.16, 0.96 },
		{ 0.24, 0.86 },
		{ 0.6, 0.7 },
		{ 1, 0.5 },
		{ 1.4, 0.3 },
		{ 1.8, 0.08 },
		{ 1.86, 0.01 },
	}, 20, { "C9762A", "F2B05A", "E99A42", "F6C37A" })
	for way = -1, 1, 2 do
		for i = 0, 6 do
			local path = {}
			for k = 0, 9 do
				local t = k / 9
				local a = (i / 7 + way * t * 0.34) * pi * 2
				local r = 0.87 * (1 - t) + 0.09
				path[k + 1] = tilt * V(sin(a) * r, 0.24 + t * 1.54, -cos(a) * r)
			end
			Sculpt.tube(head.matte, path, flat(0.035), 4, { "B8651F", "D9883A" })
		end
	end
	for i = 0, 15 do
		local a = rad(i * 137.5)
		local y = 0.78 + (i * 7 % 10) * 0.055
		local r = 1.1 - (y - 0.78) * 0.36
		sprinkle(head, C(sin(a) * r, y, -cos(a) * r + 0.06) * turn(i * 40, -math.deg(a), 90 + i * 53), 0.09, i)
	end
	for side = -1, 1, 2 do
		Sculpt.ball(head.wet, C(side * 0.36, 0.98, -1.03), V(0.19, 0.27, 0.12), ink, 10)
		Sculpt.ball(head.glow, C(side * 0.36 + 0.03, 1.05, -1.09), V(0.07, 0.08, 0.04), "FFFFFF", 6)
		Sculpt.ball(head.matte, C(side * 0.66, 0.8, -0.93) * turn(0, side * -34, 0), V(0.26, 0.15, 0.06), "FF5F9A", 8)
	end
	Sculpt.ball(head.wet, C(0, 0.76, -1.09), V(0.17, 0.2, 0.1), "9A1F4F", 9)
	-- A cherry on the side, a wafer behind the ear.
	Sculpt.ball(head.wet, C(-0.72, 1.62, -0.42), V(0.56, 0.54, 0.56), { "A80F2F", "FF3F55" }, 12)
	Sculpt.tube(
		head.matte,
		Sculpt.curve({ V(-0.72, 1.84, -0.42), V(-0.8, 2.2, -0.4), V(-1.06, 2.5, -0.3) }, 6),
		flat(0.035),
		5,
		"3F9A4A"
	)
	local wafer = C(0.98, 1.3, 0.3) * turn(-10, 0, -34)
	Sculpt.tube(head.matte, { wafer * V(0, 0, 0), wafer * V(0, 1.6, 0) }, flat(0.17), 8, function(t, a)
		return Color3.fromHex(if math.floor(a * 8 + 0.5) % 2 == 0 then "7A3F1A" else "F2B05A")
	end)

	-- A strawberry bodice with candy buttons and a cream collar.
	Sculpt.lathe(
		body.matte,
		C(),
		{
			{ 1.02, 0.44 },
			{ 0.94, 0.74, 0.7 },
			{ 0.76, 1.06, 0.62 },
			{ 0.4, 1.1, 0.62 },
			{ 0, 1.02, 0.62 },
			{ -0.4, 0.92, 0.64 },
			{ -0.76, 0.88, 0.68 },
		},
		24,
		function(t, a)
			return mix(berry, t):Lerp(Color3.fromHex("FFFFFF"), if math.floor(a * 24 + 0.5) % 4 == 0 then 0.5 else 0)
		end
	)
	for i = 0, 11 do
		local a = i / 12 * pi * 2
		Sculpt.ball(
			body.matte,
			C(sin(a) * 0.82, 0.92, -cos(a) * 0.68) * turn(0, -math.deg(a), 0),
			V(0.5, 0.42, 0.46),
			cream,
			9
		)
	end
	for i = 0, 2 do
		local y = 0.42 - i * 0.4
		Sculpt.ball(body.wet, C(0, y, -0.7), V(0.27, 0.27, 0.16), candies[i * 2 + 1], 10)
	end
	-- Shoulders are scoops: mint and vanilla, with chocolate on top.
	for side = -1, 1, 2 do
		local at = C(side * 1.26, 0.8, 0) * turn(0, 0, side * -16)
		Sculpt.ball(
			body.wet,
			at,
			V(1.24, 1.0, 1.3),
			if side == 1 then { "6FE0B8", "C4FFE6" } else { "FFD97A", "FFF6C9" },
			14
		)
		Sculpt.lathe(
			body.wet,
			at,
			{ { 0.16, 0.6 }, { 0.3, 0.55 }, { 0.46, 0.34 }, { 0.54, 0.01 } },
			22,
			{ "4A1F12", "7A3A1E", "9A5230" },
			function(t, a)
				return 1, -(1 - t) * (0.5 + 0.5 * sin(a * 6)) * 0.26
			end
		)
		for i = 0, 5 do
			local a = i * 60
			sprinkle(
				body,
				at * turn(0, a, 0) * C(0, 0.49 - i % 2 * 0.06, -0.24 - i % 2 * 0.14) * turn(90, i * 50, 0),
				0.075,
				i + 2
			)
		end
	end
	-- Three tiers of cake for a skirt, each with its own icing.
	local coat = set.on("torso", nil, nil, nil, -0.7)
	local tiers = { { "FFB0CC", "FF7FB0" }, { "FFF3D6", "FFD9A0" }, { "C9F5E2", "7FDCC0" } }
	for i = 0, 2 do
		local y, r = -0.72 - i * 0.6, 1.02 + i * 0.42
		Sculpt.lathe(
			coat.matte,
			C(0, y, 0),
			{ { 0.04, r * 0.76, 0.84 }, { -0.04, r, 0.86 }, { -0.58, r * 1.1, 0.88 }, { -0.64, r * 1.02, 0.88 } },
			30,
			tiers[i + 1]
		)
		-- Cream hangs over the edge in scallops.
		local n = 10 + i * 3
		Sculpt.lathe(
			coat.wet,
			C(0, y, 0),
			{ { -0.22, r * 1.05, 0.87 }, { -0.1, r * 1.09, 0.87 }, { 0.04, r * 1.02, 0.86 }, { 0.1, r * 0.72, 0.84 } },
			n * 4,
			cream,
			function(t, a)
				return 1, -(1 - t) ^ 2 * (0.5 + 0.5 * cos(a * n)) * 0.24
			end
		)
		for k = 0, n - 1 do
			if i == 2 and k % 2 == 0 or i == 1 and k % 3 == 0 then
				local a = (k + 0.5) / n * pi * 2
				strawberry(coat, C(sin(a) * r * 1.12, y + 0.12, -cos(a) * r * 0.96), 0.36)
			elseif i == 0 then
				local a = (k + 0.5) / n * pi * 2
				Sculpt.ball(
					coat.wet,
					C(sin(a) * r * 1.08, y - 0.02, -cos(a) * r * 0.92),
					V(0.2, 0.2, 0.2),
					candies[k % 5 + 1],
					8
				)
			end
		end
	end
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.matte, { "FFE3EC", "FFC2DA" })
	-- Candy-cane stockings.
	for i = 0, 5 do
		local top = 0.56 - i * 0.1867
		Sculpt.lathe(
			leg.wet,
			C(),
			{ { top, 0.485 }, { top - 0.09, 0.51 }, { top - 0.1867, 0.485 } },
			14,
			if i % 2 == 0 then "FFFFFF" else "FF4D6A"
		)
	end
	ring(cuff.matte, C(0, -0.3, 0), 0.5, 0.17, cream, 1, 16)
	Sculpt.ball(cuff.wet, C(0, -0.26, -0.62), V(0.26, 0.24, 0.26), "FF3F55", 9)
	Sculpt.ball(hand.matte, C(0, 0.05, 0), V(1.04, 1.6, 1.06), cream, 12)
	ring(shin.matte, C(0, -0.34, 0), 0.54, 0.16, cream, 1, 16)
	Sculpt.ball(foot.wet, C(0, 0.02, -0.2), V(1.24, 1.7, 1.66), { "4A1F12", "7A3A1E", "A8623A" }, 12)
	Sculpt.ball(foot.matte, C(0, 0.66, -0.72), V(0.5, 0.7, 0.4), cream, 9)
	return set.pieces
end

-- Lollipops for feathers.
local function candyWings(): { Piece }
	local set = studio()
	local knot = set.on("back")
	for side = -1, 1, 2 do
		Sculpt.ball(knot.wet, C(side * 0.42, 0.2, 0.32) * turn(0, 0, side * 22), V(0.94, 0.62, 0.36), berry, 12)
		Sculpt.ball(knot.wet, C(side * 0.26, -0.4, 0.3) * turn(0, 0, side * -28), V(0.32, 0.95, 0.2), berry, 10)
	end
	Sculpt.ball(knot.wet, C(0, 0.15, 0.4), V(0.42, 0.46, 0.42), { "E8407E", "FFB0D0" }, 10)
	local pops = {
		{ 62, 4.7, 1.5, "FF4D6A", "FFFFFF" },
		{ 38, 4.75, 1.65, "FF9A2E", "FFF0A0" },
		{ 15, 4.3, 1.5, "2FC98A", "E0FFF0" },
		{ -9, 3.55, 1.3, "2F9CFF", "D6F2FF" },
		{ -34, 2.75, 1.1, "9A5CFF", "F0DCFF" },
		{ 51, 2.95, 1.0, "FF5FB0", "FFE3F2" },
		{ 22, 2.75, 1.0, "FFC21F", "FFFBD6" },
	}
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.2, 0.1, 0.35), side)
		for i, pop in ipairs(pops) do
			local a = rad(pop[1] :: number)
			local way = V(side * cos(a), sin(a), 0.16)
			local long, wide = pop[2] :: number, pop[3] :: number
			local depth = if i > 5 then -0.22 else i % 2 * 0.16
			local root = V(side * 0.25, 0.1, 0.42 + depth)
			local middle = root + way.Unit * long
			Sculpt.tube(wing.matte, { root, root + way.Unit * long * 0.5, middle }, flat(0.075), 6, "FFFFFF")
			local face = CFrame.fromMatrix(middle, V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)) * turn(0, side * -8, 0)
			local r = wide * 0.62
			Sculpt.lathe(wing.wet, face * turn(90, 0, 0), {
				{ -0.15, 0.01 },
				{ -0.15, r * 0.8 },
				{ -0.08, r * 0.97 },
				{ 0.08, r * 0.97 },
				{ 0.15, r * 0.8 },
				{ 0.15, 0.01 },
			}, 18, pop[5] :: string)
			-- The swirl stands out on both faces.
			for arm = 0, 1 do
				local path = {}
				for k = 0, 20 do
					local t = k / 20
					local b = t * pi * 2.7 + arm * pi + i
					path[k + 1] = face * V(cos(b) * r * (0.04 + t * 0.9) * side, sin(b) * r * (0.04 + t * 0.9), 0)
				end
				Sculpt.tube(wing.wet, path, function(t)
					return 0.17 + sin(t * pi) * 0.05
				end, 5, pop[4] :: string)
			end
			-- A bow under every big one.
			if i <= 5 then
				local tie = CFrame.fromMatrix(
					root + way.Unit * (long - wide * 0.72),
					V(-way.Unit.Y, way.Unit.X, 0).Unit,
					V(way.Unit.X, way.Unit.Y, 0).Unit
				)
				for d = -1, 1, 2 do
					Sculpt.ball(
						wing.wet,
						tie * C(d * 0.2, 0, 0) * turn(0, 0, d * 20),
						V(0.42, 0.24, 0.2),
						pop[4] :: string,
						8
					)
				end
			end
		end
	end
	return set.pieces
end

-- A peacock that ran out of feathers and used the brush jar.
local function brushTail(): { Piece }
	local set = studio()
	local jar = set.on("back")
	Sculpt.lathe(jar.wet, C(0, -0.75, 0.45), {
		{ -0.7, 0.42 },
		{ -0.6, 0.52 },
		{ 0.1, 0.56 },
		{ 0.5, 0.5 },
		{ 0.62, 0.62 },
		{ 0.72, 0.56 },
	}, 18, { "1C6FA8", "2FA8C9", "6FE0D8", "FFFFFF", "FFC845" })
	star(jar.glow, C(0, -0.75, 1.04), 0.6)
	for side = -1, 1, 2 do
		local fan = set.on("back", "flap", V(0, -0.4, 0.45), side)
		for row = 0, 1 do
			local n = if row == 0 then 6 else 5
			for i = 0, n - 1 do
				if not (side == -1 and row == 0 and i == 0) then
					local lean = (if row == 0 then i * 17.5 else 8.75 + i * 18.5)
					local long = if row == 0 then 5.3 - i * 0.2 else 3.7 - i * 0.14
					local at = C(0, -0.4, 0.62 - row * 0.26) * turn(14, 0, side * -lean)
					local tone = rainbow[(i + row * 3) % 7 + 1]
					local wood = if row == 0 then { "0F5C7A", "1FA8A0", "7CF0D0" } else { "3A2A9A", "5A5CE0", "9CB8FF" }
					brush(fan, at, long, if row == 0 then 0.86 else 0.7, wood, tone)
					-- The eye of the feather is a blob of paint with a stare.
					local eyeAt = at * C(0, long * 0.56, -0.12)
					local wide = if row == 0 then 0.92 else 0.7
					Sculpt.lathe(
						fan.metal,
						eyeAt * turn(90, 0, 0),
						{ { -0.06, wide * 0.42, 1.24 }, { 0, wide * 0.5, 1.24 }, { 0.06, wide * 0.42, 1.24 } },
						12,
						{ "D98A1F", "FFE58A", "FFC845" }
					)
					Sculpt.ball(fan.wet, eyeAt * C(0, 0, -0.03), V(wide * 0.78, wide * 1.0, 0.24), {
						"0F8A8A",
						"4FF0C8",
					}, 9)
					Sculpt.ball(fan.wet, eyeAt * C(0, 0.03, -0.1), V(wide * 0.5, wide * 0.62, 0.22), tone, 8)
					Sculpt.ball(fan.wet, eyeAt * C(0, 0.05, -0.17), V(wide * 0.24, wide * 0.32, 0.14), ink, 6)
				end
			end
		end
	end
	return set.pieces
end

-- Auras ---------------------------------------------------------------------------------------------

-- Six ducklings march after their teacher. The last one is late.
local function duckParade(): { Piece }
	local set = studio()
	local line = set.on("floor", "orbit", V(0, 0, 0), 0.55)
	local coats = {
		{ "FF9A1F", "FFD02E", "FFEB7A" },
		{ "FFB81F", "FFE04A", "FFF6A8" },
		{ "F0689A", "FF9AC4", "FFD6E8" },
		{ "FFB81F", "FFE04A", "FFF6A8" },
		{ "2F9CE8", "7CCBFF", "D0F0FF" },
		{ "FFB81F", "FFE04A", "FFF6A8" },
		{ "2FB88A", "7CE8BE", "D0FFE8" },
	}
	for i = 0, 6 do
		local late = if i == 6 then 16 else 0
		local at = turn(0, 150 - i * 43 - late, 0) * C(0, -3.1, -3) * turn(0, 90, 0)
		local size = if i == 0 then 1.8 else 1.28
		local bob = at * C(0, i % 2 * 0.16, 0) * turn(if i == 6 then -14 else 0, 0, i % 2 * 8 - 4)
		duckling(line, bob, size, coats[i + 1], true)
		for side = -1, 1, 2 do
			Sculpt.ball(
				line.wet,
				at * C(side * 0.18 * size, 0.04, (side * (i % 2 * 2 - 1)) * 0.2 * size),
				V(0.24, 0.1, 0.36) * size,
				"FF8A1F",
				7
			)
		end
		if i == 0 then
			beret(line, bob * C(0.05, 1.76, -0.34) * turn(0, 0, -14), 1.05, "B3183F", "FF4D5E")
			-- The teacher carries a brush like a flag.
			brush(line, bob * C(0.72, 0.4, -0.2) * turn(-10, 0, -10), 2.5, 0.5, { "2F7BE0", "7CC4FF" }, "FF3F6A")
		elseif i == 6 then
			-- Sweat.
			drop(line.glow, bob * C(0.5, 1.36, -0.1) * turn(0, 0, -30), 0.34, 0.2, "4FB8FF")
		else
			-- Everyone else balances a blob of paint.
			Sculpt.ball(line.glow, bob * C(0, 1.46, -0.25), V(0.42, 0.32, 0.42), rainbow[i + 1], 9)
		end
	end
	-- Ripples, as if the ground were a pond.
	local pond = set.on("floor", "orbit", V(0, 0, 0), 0.3)
	for i = 0, 2 do
		ring(pond.glow, C(0, -3.08, 0), 2.1 + i * 0.85, 0.035, ({ "7CD8FF", "4FB8FF", "2F9CF0" })[i + 1], 1, 36)
	end
	-- Wet footprints in every colour.
	local floor = set.on("floor", "orbit", V(0, 0, 0), 0.12)
	for i = 0, 23 do
		local side = i % 2 * 2 - 1
		local at = turn(0, i * 15, 0) * C(0, -3.06, -3 - side * 0.2) * turn(0, 90, 0)
		for toe = -1, 1 do
			Sculpt.ball(
				floor.glow,
				at * turn(0, toe * -32, 0) * C(0, 0, -0.2),
				V(0.15, 0.06, 0.5),
				rainbow[i % 7 + 1],
				5
			)
		end
	end
	return set.pieces
end

-- A small storm that picked one person.
local function rainCloud(): { Piece }
	local set = studio()
	local cloud = set.on("above", "hover", V(0, 2.5, 0.5), 1)
	local centre = C(0, 2.55, 0.5)
	for _, puff in ipairs({
		{ 0, 0.18, 0, 1.9 },
		{ 0.98, -0.02, 0, 1.5 },
		{ -0.98, 0, 0.02, 1.56 },
		{ 1.72, -0.22, 0.05, 1.04 },
		{ -1.76, -0.2, 0, 1.1 },
		{ 0.5, 0.66, 0.12, 1.22 },
		{ -0.46, 0.58, 0.1, 1.3 },
		{ 0.45, -0.28, -0.12, 1.24 },
		{ -0.5, -0.3, -0.1, 1.2 },
	}) do
		Sculpt.ball(
			cloud.matte,
			centre * C(puff[1], puff[2], puff[3]),
			V(puff[4], puff[4] * 0.84, puff[4] * 0.86),
			{ "5A6BA8", "93A8DC", "DCE8FF", "FFFFFF" },
			14
		)
	end
	for side = -1, 1, 2 do
		eye(cloud, centre * C(side * 0.42, 0.14, -0.86), 0.46, V2(0, -0.14))
		-- Angry brows and puffed cheeks.
		Sculpt.tube(cloud.matte, {
			centre * V(side * 0.14, 0.34, -1.1),
			centre * V(side * 0.42, 0.48, -1.1),
			centre * V(side * 0.74, 0.6, -1),
		}, flat(0.085), 6, "2F3A6E")
		Sculpt.ball(cloud.matte, centre * C(side * 0.82, -0.14, -0.78), V(0.36, 0.22, 0.12), "FF8FB0", 8)
	end
	local mouth = {}
	for i = 0, 8 do
		local x = (i / 8 - 0.5) * 2
		mouth[i + 1] = centre * V(x * 0.24, -0.22 - x * x * 0.14, -0.99)
	end
	Sculpt.tube(cloud.matte, mouth, flat(0.055), 6, "2F3A6E")
	-- A rainbow is already waiting behind it.
	for i = 0, 5 do
		local path = {}
		for k = 0, 18 do
			local a = k / 18 * pi
			local r = 2.0 - i * 0.17
			path[k + 1] = centre * V(cos(a) * r, sin(a) * r - 0.1, 0.42)
		end
		Sculpt.tube(cloud.glow, path, flat(0.095), 6, rainbow[i + 1])
	end
	-- Lightning, and drops that forgot to fall.
	local bolt = {
		V2(0.1, 0.72),
		V2(-0.3, -0.06),
		V2(-0.04, -0.02),
		V2(-0.18, -0.8),
		V2(0.34, 0.12),
		V2(0.06, 0.1),
		V2(0.34, 0.72),
	}
	for side = -1, 1, 2 do
		Sculpt.puff(
			cloud.glow,
			centre * C(side * 1.5, -1.1, -0.2) * turn(0, 0, side * 14),
			bolt,
			0.3,
			"FFB01F",
			"FFE93F"
		)
	end
	for i = 0, 7 do
		local x = -1.35 + i * 0.386
		if math.abs(x) > 0.5 then
			drop(
				cloud.wet,
				centre * C(x, -1.05 - (i * 3 % 4) * 0.32, 0.1 + i % 2 * 0.4),
				0.5,
				0.24,
				{ rainbow[i % 7 + 1], "FFFFFF" }
			)
		end
	end
	-- More of the same weather, all the way down.
	local rain = set.on("torso", "orbit", V(0, 0, 0), -0.7)
	for i = 0, 17 do
		local a = i * 2.4
		local r = 1.95 + i % 3 * 0.32
		local long = 0.55 + i % 4 * 0.12
		drop(rain.wet, C(sin(a) * r, 1.9 - i * 0.27, -cos(a) * r), long, 0.26, {
			rainbow[i % 7 + 1],
			rainbow[i % 7 + 1],
			"FFFFFF",
		})
	end
	-- The puddle underneath is every colour at once.
	local pool = set.on("floor", "orbit", V(0, 0, 0), 0.2)
	Sculpt.lathe(
		pool.matte,
		C(0, -3.12, 0),
		{ { 0, 2.7 }, { 0.07, 2.62 }, { 0.09, 2.2 }, { 0.08, 1.5 }, { 0.08, 0.8 }, { 0.08, 0.01 } },
		40,
		function(t, a)
			return mix({ "2F6BE8", "2FA0F0", "2FC9A8", "FFC21F", "FF6FA8", "9A5CFF" }, t + sin(a * pi * 6) * 0.06)
		end,
		function(t, a)
			return 1 + (1 - t) * (sin(a * 3) * 0.07 + sin(a * 5 + 1) * 0.06), 0
		end
	)
	for i = 0, 2 do
		local a = i * 2.1
		ring(pool.glow, C(sin(a) * 1.5, -3.0, cos(a) * 1.5), 0.34 + i * 0.16, 0.03, "D6F6FF", 1, 18)
	end
	return set.pieces
end

-- Stickers of bad drawings that got up and walked away.
local function doodleAura(): { Piece }
	local set = studio()
	local function round(n: number, shape: (number) -> Vector2): { Vector2 }
		local outline = {}
		for i = 0, n - 1 do
			outline[i + 1] = shape(i / n * pi * 2)
		end
		return outline
	end
	-- Cuts the corners off twice, so a rough outline becomes a hand-drawn curve.
	local function soft(points: { Vector2 }): { Vector2 }
		for _ = 1, if #points > 10 then 1 else 2 do
			local more = {}
			for i, p in ipairs(points) do
				local q = points[i % #points + 1]
				table.insert(more, p:Lerp(q, 0.22))
				table.insert(more, p:Lerp(q, 0.78))
			end
			points = more
		end
		return points
	end
	local shapes = {
		-- Sun
		round(32, function(a)
			local r = 0.52 + (if math.floor(a / (pi / 16) + 0.5) % 4 < 2 then 0.26 else 0)
			return V2(cos(a) * r, sin(a) * r)
		end),
		-- Cat
		soft({
			V2(-0.6, 0.1),
			V2(-0.62, 0.78),
			V2(-0.24, 0.5),
			V2(0.22, 0.48),
			V2(0.64, 0.82),
			V2(0.6, 0.06),
			V2(0.5, -0.42),
			V2(0.05, -0.62),
			V2(-0.46, -0.44),
		}),
		-- Heart
		round(24, function(a)
			local x = 16 * sin(a) ^ 3
			local y = 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)
			return V2(x, y + 2) / 22
		end),
		-- Ghost
		soft({
			V2(-0.52, -0.66),
			V2(-0.56, 0.1),
			V2(-0.4, 0.56),
			V2(0, 0.76),
			V2(0.4, 0.56),
			V2(0.56, 0.1),
			V2(0.54, -0.66),
			V2(0.34, -0.46),
			V2(0.16, -0.7),
			V2(-0.04, -0.46),
			V2(-0.26, -0.7),
		}),
		-- Star
		Sculpt.star(5, 1.66, 0.52),
		-- Potato, or a dog
		soft({
			V2(-0.7, 0),
			V2(-0.68, 0.3),
			V2(-0.62, 0.8),
			V2(-0.36, 0.46),
			V2(-0.06, 0.4),
			V2(0.24, 0.76),
			V2(0.36, 0.4),
			V2(0.7, 0.36),
			V2(0.78, -0.06),
			V2(0.56, -0.46),
			V2(0, -0.5),
			V2(-0.5, -0.42),
		}),
	}
	local fills = {
		{ "FFB01F", "FFE93F" },
		{ "FF7A2B", "FFA94A" },
		{ "F02F5F", "FF6A8F" },
		{ "5FB4FF", "BFE4FF" },
		{ "1FB57A", "5FE8A8" },
		{ "7A4CF0", "B08AFF" },
	}
	local dance = set.on("torso", "orbit", V(0, 0, 0), 0.8)
	for i, small in ipairs(shapes) do
		local outline = {}
		for k, p in ipairs(small) do
			outline[k] = p * 1.25
		end
		local at = turn(0, i * 60, 0) * C(0, 0.35 + sin(i * 2.4) * 0.6, -2.95) * turn(-6, 0, sin(i * 5) * 14)
		-- White rim, ink line, colour: the look of a cut-out sticker.
		local back, line = {}, {}
		for k, p in ipairs(outline) do
			back[k] = p * 1.24
			line[k] = at * V(p.X, p.Y, 0)
		end
		table.insert(line, line[1])
		table.insert(line, line[2])
		Sculpt.puff(dance.matte, at, back, 0.02, "FFFFFF", "FFFFFF")
		plump(dance.wet, at, outline, 0.46, fills[i][1], fills[i][2])
		local rim = {}
		for k, p in ipairs(outline) do
			rim[k] = at * V(p.X * 1.24, p.Y * 1.24, 0)
		end
		table.insert(rim, rim[1])
		table.insert(rim, rim[2])
		Sculpt.tube(dance.matte, rim, flat(0.06), 5, "FFFFFF")
		Sculpt.tube(dance.matte, line, flat(0.065), 5, ink)
		-- Faces look out on one side and in on the other, so there is always one to see.
		for face = -1, 1, 2 do
			local front = at * C(0, 0, face * 0.22)
			local gap = 0.18
			for side = -1, 1, 2 do
				local big = if side == 1 then 0.17 else 0.12
				Sculpt.ball(dance.matte, front * C(side * gap, 0.1, 0), V(big, big * 1.3, 0.1), ink, 7)
			end
			local smile = {}
			for k = 0, 6 do
				local x = (k / 6 - 0.5) * 2
				local up = if i == 6 or i == 2 then -1 else 1
				smile[k + 1] = front * V(x * 0.17, -0.14 + (x * x - 0.5) * 0.1 * up, 0)
			end
			Sculpt.tube(dance.matte, smile, flat(0.035), 5, ink)
		end
		-- Stick legs in mid-step, and arms in the air.
		local limbs = at * C(0, -0.12, 0)
		for side = -1, 1, 2 do
			Sculpt.tube(dance.matte, {
				limbs * V(side * 0.2, -0.5, 0),
				limbs * V(side * 0.3, -0.95, 0),
				limbs * V(side * 0.24 + 0.1, -1.35, side * 0.12),
				limbs * V(side * 0.24 + 0.3, -1.35, side * 0.12),
			}, flat(0.05), 5, ink)
			Sculpt.tube(dance.matte, {
				limbs * V(side * 0.66, 0, 0),
				limbs * V(side * 1.12, 0.12 * side, 0),
				limbs * V(side * 1.3, 0.62, 0),
			}, flat(0.05), 5, ink)
		end
	end
	-- One long crayon scribble around the feet ties them together.
	local floor = set.on("floor", "orbit", V(0, 0, 0), -0.4)
	for loop = 0, 2 do
		local path = {}
		for i = 0, 72 do
			local a = i / 72 * pi * 2
			local r = 2.35 + loop * 0.4 + sin(a * 12 + loop * 2) * 0.24
			path[i + 1] = V(sin(a) * r, -3.02, -cos(a) * r)
		end
		Sculpt.tube(floor.glow, path, flat(0.045), 5, ({ "FF4D9E", "FFC21F", "3FB8FF" })[loop + 1])
	end
	return set.pieces
end

-- Light, particles and ribbons ----------------------------------------------------------------------

local function spray(host: string, at: Vector3, box: Vector3, look: string, tones: { string }, more: any): Kit.Spark
	return {
		host = host,
		at = at,
		box = box,
		look = look,
		tones = tones,
		rate = more.rate or 8,
		size = more.size or 0.5,
		life = more.life or 1.2,
		speed = more.speed or 0.4,
		rise = more.rise,
	}
end

Fun.sparks = {
	duck = {
		spray(
			"torso",
			V(0, -0.6, 0),
			V(3.6, 0.6, 3),
			"soft",
			{ "FFFFFF", "BFEFFF" },
			{ rate = 7, size = 0.5, life = 1.8, rise = 1.4 }
		),
	},
	octopus = {
		spray("torso", V(0, -2, 0), V(4, 1, 3.6), "drop", { "3A1A7A", "B02FA8" }, { rate = 6, size = 0.36, rise = -4 }),
		spray(
			"head",
			V(0, 1.8, 0),
			V(2.8, 1.8, 2.6),
			"glint",
			{ "FFFFFF", "FF9AD0" },
			{ rate = 6, size = 0.55, life = 0.9 }
		),
	},
	dessert = {
		spray(
			"torso",
			V(0, -1.4, 0),
			V(3.6, 2, 3.2),
			"star",
			{ "FFFFFF", "FF9AC4" },
			{ rate = 8, size = 0.4, rise = 0.8 }
		),
	},
	brushArms = {
		spray(
			"back",
			V(2.6, 1.6, 0.4),
			V(2, 4, 0.8),
			"drop",
			{ "FF4D9E", "FFC21F" },
			{ rate = 6, size = 0.36, rise = -6 }
		),
		spray(
			"back",
			V(-2.6, 1.6, 0.4),
			V(2, 4, 0.8),
			"drop",
			{ "3FD27F", "2F9CFF" },
			{ rate = 6, size = 0.36, rise = -6 }
		),
	},
	candyWings = {
		spray(
			"back",
			V(2.6, 1.8, 0.5),
			V(3.4, 4, 0.6),
			"star",
			{ "FFE27A", "FF7AB8" },
			{ rate = 7, size = 0.42, life = 1.5, rise = -1.4 }
		),
		spray(
			"back",
			V(-2.6, 1.8, 0.5),
			V(3.4, 4, 0.6),
			"star",
			{ "8FE9FF", "B88BFF" },
			{ rate = 7, size = 0.42, life = 1.5, rise = -1.4 }
		),
	},
	brushTail = {
		spray(
			"back",
			V(0, 3, 0.4),
			V(8, 4, 0.6),
			"glint",
			{ "FFFFFF", "FFE27A" },
			{ rate = 14, size = 0.7, life = 0.9 }
		),
	},
	duckParade = {
		spray(
			"floor",
			V(0, -2.8, 0),
			V(6, 0.2, 6),
			"soft",
			{ "FFFFFF", "BFEFFF" },
			{ rate = 8, size = 0.36, rise = 1.2 }
		),
	},
	rainCloud = {
		spray(
			"above",
			V(0, 1.7, 0.5),
			V(3, 0.2, 1.4),
			"drop",
			{ "3FB8FF", "9CE8FF" },
			{ rate = 16, size = 0.34, life = 0.9, rise = -9 }
		),
		spray(
			"above",
			V(0, 1.7, 0.5),
			V(3, 0.2, 1.4),
			"drop",
			{ "FF7AC4", "FFD75E" },
			{ rate = 8, size = 0.34, life = 0.9, rise = -9 }
		),
	},
	doodleAura = {
		spray("torso", V(0, 0, 0), V(6, 3, 6), "glint", { "FFFFFF", "FFE27A" }, { rate = 10, size = 0.5 }),
	},
} :: { [string]: { Kit.Spark } }

local function trails(x: number, y: number, z: number, first: string, last: string): { Kit.Ribbon }
	local list: { Kit.Ribbon } = {}
	for side = -1, 1, 2 do
		table.insert(list, {
			motion = "flap",
			side = side,
			a = V(side * x, y, z),
			b = V(side * (x - 0.2), y - 0.5, z),
			tones = { first, last },
			life = 0.6,
		})
	end
	return list
end

Fun.ribbons = {
	candyWings = trails(4.4, 3.6, 0.9, "FFD75E", "FF7AB8"),
	brushTail = trails(4.2, 2.6, 0.6, "7CF0D0", "FF7AB8"),
} :: { [string]: { Kit.Ribbon } }

Fun.build = {
	duck = duckOutfit,
	octopus = octopusOutfit,
	dessert = dessertOutfit,
	brushArms = brushArms,
	candyWings = candyWings,
	brushTail = brushTail,
	duckParade = duckParade,
	rainCloud = rainCloud,
	doodleAura = doodleAura,
} :: { [string]: () -> { Piece } }

return Fun
