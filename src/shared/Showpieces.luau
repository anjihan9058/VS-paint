--!strict
-- The showiest costumes, wings and auras, sculpted as smooth meshes instead of stacked blocks.
-- Front is -Z. Offsets are studs on a classic body, measured from the middle of the chest or head.
-- A piece hangs on the chest, the head or a limb. "floor" follows the chest, but its -3.14 is the ground.
-- Pieces with a motion turn around their pivot.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Show = {}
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

local rainbow = { "FF4D5E", "FF8A2B", "FFD02E", "3FD27F", "2FB4FF", "7A5CFF", "FF5FB0" }

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

-- A frame at `spot` whose +Y points along `way`.
local function aim(spot: Vector3, way: Vector3, face: Vector3?): CFrame
	local up = way.Unit
	local front = face or V(0, 0, 1)
	if math.abs(up:Dot(front)) > 0.95 then
		front = V(0, 1, 0)
	end
	local right = up:Cross(front).Unit
	return CFrame.fromMatrix(spot, right, up, right:Cross(up))
end

-- Collects clay by place and material. Each pair becomes one mesh, so a costume costs few draw calls.
local function studio()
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

local function ring(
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

local function taper(wide: number, tip: number?): (number, number) -> number
	return function(t)
		return wide * (1 - t) + (tip or 0.01)
	end
end

local function cone(clay: any, at: CFrame, long: number, wide: number, paint: Sculpt.Paint, sides: number?)
	Sculpt.lathe(
		clay,
		at,
		{ { 0, wide * 0.5 }, { long * 0.35, wide * 0.42 }, { long * 0.75, wide * 0.18 }, { long, 0.01 } },
		sides or 7,
		paint
	)
end

local function drop(clay: any, at: CFrame, long: number, wide: number, paint: Sculpt.Paint)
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
local function feather(clay: any, at: CFrame, long: number, wide: number, stops: { string }, rim: string, bend: number)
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
local function limb(clay: any, paint: Sculpt.Paint, puff: number?, low: number?)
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

-- Milky way -----------------------------------------------------------------------------------------

local night = { "120B3E", "241470", "4B2BB8", "8A3BE0", "E458D6", "FF9AE8" }

local function star(clay: any, at: CFrame, wide: number, tone: string?)
	Sculpt.puff(clay, at, Sculpt.star(5, wide, 0.48), wide * 0.36, tone or "FFC52E", "FFF6C4")
end

local function twinkle(clay: any, at: CFrame, wide: number, tone: string?)
	Sculpt.puff(clay, at, Sculpt.star(4, wide, 0.22), wide * 0.2, tone or "BFF6FF", "FFFFFF")
end

local function crescent(clay: any, at: CFrame, wide: number)
	local outline = {}
	for i = 0, 12 do
		local a = rad(50 + i * 260 / 12)
		table.insert(outline, V2(cos(a) * wide / 2, sin(a) * wide / 2))
	end
	for i = 0, 10 do
		local a = rad(296 - i * 232 / 10)
		table.insert(outline, V2(cos(a) * wide * 0.37 + wide * 0.17, sin(a) * wide * 0.37))
	end
	local path = {}
	-- A plump tube reads better than a flat plate: thick in the middle, sharp at the horns.
	for i = 0, 16 do
		local a = rad(48 + i * 264 / 16)
		path[i + 1] = at * V(cos(a) * wide * 0.42, sin(a) * wide * 0.42, 0)
	end
	Sculpt.tube(clay, path, function(t)
		return 0.012 + sin(t * pi) ^ 0.8 * wide * 0.17
	end, 8, { "FFD24A", "FFF3B0", "FFD24A" }, 0.8)
end

local function galaxyOutfit(): { Piece }
	local set = studio()
	local body, head = set.on("torso"), set.on("head")
	local coat = set.on("torso", nil, nil, nil, -0.7)

	-- Fitted coat, then a skirt that opens at the front and shows its pink lining.
	Sculpt.lathe(
		body.matte,
		C(),
		{
			{ 1.06, 0.42 },
			{ 0.96, 0.72, 0.68 },
			{ 0.8, 1.06, 0.6 },
			{ 0.45, 1.13, 0.6 },
			{ 0, 1.06, 0.6 },
			{ -0.45, 0.94, 0.63 },
			{ -0.78, 0.9, 0.66 },
		},
		24,
		function(t, a)
			local front = math.max(0, cos(a * pi * 2)) ^ 6
			-- A band of nebula runs from the left shoulder to the right hip.
			local band = math.max(0, cos((a + t * 0.32 - 0.1) * pi * 4)) ^ 3
			return mix(night, 0.08 + t * 0.3)
				:Lerp(Color3.fromHex("5A35D8"), front * (1 - t) * 0.6)
				:Lerp(Color3.fromHex("E458D6"), band * 0.55)
		end
	)
	local function skirt(u: number, v: number): Vector3
		local a = rad(24 + u * 312)
		local wave = sin(u * pi * 13) * 0.1 * v
		local r = 0.9 + v ^ 1.25 * 0.95 + wave
		return V(sin(a) * r, -0.72 - v * 1.95 - math.abs(cos(a / 2)) * 0.28 * v, -cos(a) * r * (0.7 + v * 0.16))
	end
	Sculpt.sheet(coat.matte, 34, 8, 0.07, skirt, function(v, u)
		return mix(night, 0.2 + v * 0.8 + sin(u * pi * 13) * 0.05)
	end, { "FF7AD9", "FFC2F0" })
	local hem, left, right = {}, {}, {}
	for i = 0, 40 do
		hem[i + 1] = skirt(i / 40, 1)
	end
	for i = 0, 8 do
		left[i + 1], right[i + 1] = skirt(0, i / 8), skirt(1, i / 8)
	end
	for _, path in ipairs({ hem, left, right }) do
		Sculpt.tube(coat.metal, path, function()
			return 0.055
		end, 5, "FFC845")
	end
	for i, spot in ipairs({
		{ 0.12, 0.5 },
		{ 0.2, 0.8 },
		{ 0.3, 0.42 },
		{ 0.38, 0.78 },
		{ 0.62, 0.78 },
		{ 0.7, 0.42 },
		{ 0.8, 0.8 },
		{ 0.88, 0.5 },
	}) do
		local at = skirt(spot[1], spot[2])
		local out = V(at.X, 0.25, at.Z).Unit
		local frame =
			CFrame.fromMatrix(at + out * 0.06, V(0, 1, 0):Cross(out).Unit, out:Cross(V(0, 1, 0):Cross(out)).Unit, out)
		if i % 2 == 0 then
			twinkle(coat.glow, frame, 0.42)
		else
			star(coat.glow, frame * turn(0, 0, i * 20), 0.3)
		end
	end
	-- Belt, buttons and the big star.
	ring(body.metal, C(0, -0.74, 0), 0.94, 0.11, { "FFC845", "FFE9A0", "FFC845" }, 0.72)
	star(body.glow, C(0, -0.74, -0.76), 0.5)
	star(body.glow, C(0, 0.26, -0.72), 0.78)
	for i, spot in ipairs({ { -0.62, 0.52 }, { 0.6, 0.56 }, { -0.5, -0.12 }, { 0.52, -0.22 }, { -0.3, -0.42 } }) do
		twinkle(body.glow, C(spot[1], spot[2], -0.66) * turn(0, -spot[1] * 34, i * 20), 0.3 - i % 2 * 0.1)
	end
	local chain = Sculpt.curve(
		{ V(-0.82, 0.74, -0.52), V(-0.44, 0.34, -0.7), V(0, 0.2, -0.74), V(0.44, 0.34, -0.7), V(0.82, 0.74, -0.52) },
		16
	)
	Sculpt.tube(body.metal, chain, function()
		return 0.045
	end, 5, "FFD75E")
	-- A tall collar around the back of the head.
	local function collar(u: number, v: number): Vector3
		local a = rad(52 + u * 256)
		local r = 0.72 + v * 0.62
		return V(sin(a) * r, 0.86 + v * (0.6 + 0.5 * sin(u * pi)), -cos(a) * r * 0.86 + v * 0.1)
	end
	Sculpt.sheet(body.matte, 18, 4, 0.07, collar, { "3B1FA0", "6A35D8" }, { "B044E8", "FF8FE4" })
	local brim = {}
	for i = 0, 22 do
		brim[i + 1] = collar(i / 22, 1)
	end
	Sculpt.tube(body.metal, brim, function()
		return 0.055
	end, 5, "FFC845")
	for side = -1, 1, 2 do
		-- Domed shoulders with a fringe of golden drops.
		Sculpt.ball(
			body.matte,
			C(side * 1.24, 0.82, 0) * turn(0, 0, side * -14),
			V(1.24, 0.72, 1.3),
			{ "7A3BEA", "3B1FA0" },
			14
		)
		ring(body.metal, C(side * 1.27, 0.72, 0) * turn(0, 0, side * -14), 0.62, 0.07, "FFC845", 1.04, 18)
		star(body.glow, C(side * 1.36, 1.2, 0) * turn(-90, 0, side * 14), 0.44)
		for i = -2, 2 do
			local a = i * 0.5
			drop(
				body.metal,
				C(side * (1.27 + cos(a) * 0.58), 0.42 - cos(a) * 0.12, sin(a) * 0.62),
				0.42,
				0.17,
				"FFD75E"
			)
		end
	end
	-- The cape: deep folds from midnight to pink, on its own hinge.
	local cape = set.on("torso", "sway", V(0, 0.82, 0.6), 1, 0.8)
	local function drape(u: number, v: number): Vector3
		local x = (u - 0.5) * 2
		local folds = cos(x * pi * 3.5) * 0.13 * v
		return V(
			x * (0.98 + v * 0.85),
			0.86 - v * 3.3 - (1 - x * x) * 0.22 * v,
			0.66 + v * 0.75 + folds - x * x * 0.32 * (1 - v * 0.4)
		)
	end
	Sculpt.sheet(cape.matte, 24, 10, 0.07, drape, { "FF7AD9", "8A3BE0" }, function(v, u)
		return mix(night, v * 1.02 + cos((u - 0.5) * pi * 7) * 0.05)
	end)
	local edge = {}
	for i = 0, 30 do
		edge[i + 1] = drape(i / 30, 1)
	end
	Sculpt.tube(cape.metal, edge, function()
		return 0.06
	end, 5, "FFC845")
	for i, spot in ipairs({
		{ 0.5, 0.26, 0.62 },
		{ 0.25, 0.42, 0.3 },
		{ 0.72, 0.4, 0.36 },
		{ 0.36, 0.62, 0.4 },
		{ 0.62, 0.66, 0.28 },
		{ 0.16, 0.72, 0.34 },
		{ 0.85, 0.74, 0.4 },
		{ 0.5, 0.84, 0.36 },
	}) do
		local at = drape(spot[1], spot[2]) + V(0, 0, 0.09)
		if i == 1 then
			crescent(cape.glow, C(at) * turn(-12, 180, -20), 0.74)
		elseif i % 2 == 0 then
			twinkle(cape.glow, C(at) * turn(-12, 0, 0), spot[3] * 1.3)
		else
			star(cape.glow, C(at) * turn(-12, 0, i * 24), spot[3])
		end
	end

	-- A plush beret with a spiral galaxy painted on it.
	local tilt = C(0.02, 0.52, 0.02) * turn(-5, 0, -9)
	Sculpt.lathe(
		head.matte,
		tilt,
		{
			{ 0, 0.74 },
			{ 0.1, 0.9 },
			{ 0.18, 1.2 },
			{ 0.34, 1.36 },
			{ 0.52, 1.3 },
			{ 0.68, 1.04 },
			{ 0.77, 0.7 },
			{ 0.81, 0.34 },
			{ 0.82, 0.01 },
		},
		30,
		function(t, a)
			local arm = 0.5 + 0.5 * cos(a * pi * 4 + t * 9)
			return mix(night, 0.12 + arm ^ 2 * 0.5 + math.max(0, t - 0.62) * 0.9)
		end
	)
	ring(head.metal, tilt * C(0, 0.05, 0), 0.83, 0.1, { "FFC845", "FFE9A0", "FFC845" }, 1, 26)
	Sculpt.tube(
		head.metal,
		Sculpt.curve({ tilt * V(0, 0.8, 0), tilt * V(0.05, 1.05, 0), tilt * V(0.2, 1.2, 0) }, 6),
		taper(0.09, 0.04),
		6,
		"FFC845"
	)
	crescent(head.glow, tilt * C(0.62, 0.62, -1.14) * turn(-14, -24, -16), 0.74)
	star(head.glow, tilt * C(0.3, 1.36, 0) * turn(0, 0, 14), 0.5)
	-- Little planets on a tilted orbit.
	local orbit = set.on("head", "orbit", V(0, 0.86, 0), 1)
	local plane = C(0, 0.86, 0) * turn(10, 0, 6)
	local worlds =
		{ { "FF9A5A", "FFD9A0", "FF7A4A" }, { "4FE3FF", "2F7DE8", "BDF6FF" }, { "FF7AD9", "B044E8", "FFC2F0" } }
	for i, tones in ipairs(worlds) do
		local at = plane * turn(0, i * 120, 0) * C(0, 0, -1.95)
		Sculpt.ball(orbit.glow, at * turn(0, 0, 20), V(1, 1, 1) * (0.5 - i * 0.05), tones, 12)
		if i == 1 then
			Sculpt.lathe(
				orbit.metal,
				at * turn(24, 0, 20),
				{ { -0.01, 0.34 }, { 0.02, 0.4 }, { 0.02, 0.54 }, { -0.01, 0.56 } },
				20,
				{ "FFE9A0", "FFC845" }
			)
		end
		for k = 1, 3 do
			twinkle(
				orbit.glow,
				plane * turn(0, i * 120 + k * 28, 0) * C(0, sin(k * 2) * 0.1, -1.95),
				0.3 - k * 0.05,
				"FFE9A0"
			)
		end
	end

	-- Puffed sleeves, gloves and boots.
	local arm, cuff, glove = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, boot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.matte, { "3B1FA0", "2E1A86" })
	-- Wide cuffs with a golden edge.
	Sculpt.lathe(
		cuff.matte,
		C(),
		{ { 0.12, 0.5 }, { -0.1, 0.58 }, { -0.42, 0.72 }, { -0.5, 0.7 }, { -0.5, 0.5 } },
		16,
		{ "4B2BB8", "8A3BE0", "E458D6" }
	)
	ring(cuff.metal, C(0, -0.47, 0), 0.72, 0.07, "FFC845", 1, 18)
	star(cuff.glow, C(0, -0.18, -0.64) * turn(-12, 0, 0), 0.42)
	Sculpt.ball(glove.matte, C(), V(1.02, 1.6, 1.02), { "D9CCFF", "FFFFFF" }, 12)
	limb(leg.matte, { "1B1056", "241470" })
	-- Tall golden boots.
	Sculpt.lathe(
		shin.metal,
		C(),
		{ { 0.14, 0.52 }, { 0.1, 0.62 }, { 0, 0.6 }, { -0.3, 0.54 }, { -0.54, 0.56 } },
		16,
		{ "FFE9A0", "FFC845", "D98A1F" }
	)
	star(shin.glow, C(0, -0.04, -0.62), 0.4)
	Sculpt.ball(boot.metal, C(0, 0.1, -0.08), V(1.12, 1.7, 1.3), { "D98A1F", "FFC845", "FFE9A0" }, 12)
	return set.pieces
end

local function galaxyWings(): { Piece }
	local set = studio()
	local core = set.on("back")
	star(core.glow, C(0, 0.34, 0.5), 1)
	ring(core.metal, C(0, 0.34, 0.42) * turn(90, 0, 0), 0.6, 0.09, { "FFC845", "FFE9A0", "FFC845" })
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.24, 0.4, 0.3), side)
		local arm = Sculpt.curve(
			{ V(side * 0.2, 0.3, 0.4), V(side * 0.95, 1.35, 0.62), V(side * 1.9, 2.15, 0.68), V(side * 2.7, 2.35, 0.6) },
			14
		)
		Sculpt.tube(wing.metal, arm, taper(0.19, 0.07), 8, { "FFC845", "FFF0B8" })
		local rows = {
			{
				n = 11,
				long = 4.5,
				wide = 0.86,
				z = 0.52,
				rim = "7A5CFF",
				stops = { "2A1878", "4B2BB8", "8A46F5", "F06AE0" },
			},
			{ n = 9, long = 2.7, wide = 0.7, z = 0.68, rim = "FFC2F0", stops = { "5A2FD0", "B044E8", "FF7AD9" } },
			{ n = 7, long = 2.2, wide = 0.66, z = 0.34, rim = "FFC2F0", stops = { "8A3BE0", "E458D6", "FFB0EC" } },
			{ n = 7, long = 1.35, wide = 0.56, z = 0.82, rim = "FFFFFF", stops = { "2F7DE8", "4FD8FF", "D6FBFF" } },
		}
		for line, row in ipairs(rows) do
			for i = 0, row.n - 1 do
				local down = i / (row.n - 1)
				local root = arm[math.clamp(math.floor((1 - down) * 13) + 2, 1, 15)]
				-- The longest quills sweep up and out, the last ones hang by the hips.
				local lean = 24 + down ^ 0.9 * 126
				local long = row.long * (1 - down * 0.55) * (if i == 0 then 0.9 else 1)
				local at = C(root.X, root.Y, row.z - i * 0.008) * turn(0, side * 10, side * -lean)
				local bend = if side == 1 then 0.16 else -0.16
				feather(if line == 4 then wing.wet else wing.matte, at, long, row.wide, row.stops, row.rim, bend)
				if line == 1 then
					local tip = at * V(-bend * long * 0.35, long + 0.16, -bend * long * 0.5)
					twinkle(
						wing.glow,
						C(tip) * turn(0, 0, i * 15),
						if i % 2 == 0 then 0.5 else 0.34,
						if i % 2 == 0 then "FFE27A" else "BFF6FF"
					)
					-- A glowing quill down the middle.
					Sculpt.tube(wing.glow, {
						at * V(0, long * 0.1, 0.06),
						at * V(-bend * long * 0.09, long * 0.5, 0.06 - bend * long * 0.125),
						at * V(-bend * long * 0.25, long * 0.85, 0.05 - bend * long * 0.36),
					}, taper(0.045), 4, { "4FD8FF", "FF9AE8" })
				end
			end
		end
	end
	return set.pieces
end

-- Paint dragon --------------------------------------------------------------------------------------

local scarlet = { "FF6A4A", "EE2F45", "B3183F" }

-- Alternating light and dark corners read as scales.
local function scales(stops: { string }, count: number): (number, number) -> Color3
	local dark = Color3.fromHex("7A0F33")
	return function(t, a)
		local row = math.floor(t * count + 0.5)
		local tone = mix(stops, t)
		return if (row + math.floor(a * 24 + 0.5)) % 2 == 0 then tone else tone:Lerp(dark, 0.4)
	end
end

local function claws(clay: any, at: CFrame, long: number, wide: number, spread: number)
	for i = -1, 1 do
		cone(clay, at * C(i * spread, 0, 0) * turn(0, 0, i * -10), long, wide, { "FFC845", "FFF6D0" }, 6)
	end
end

local function dragonOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- The hood wraps the head and closes over it.
	local function hood(u: number, v: number): Vector3
		local open = 46 * (1 - v ^ 4)
		local a = rad(open + u * (360 - open * 2))
		local up = sin(v * pi / 2)
		local r = 1.02 * cos(math.max(0, v - 0.35) / 0.65 * pi / 2) ^ 0.6
		return V(sin(a) * r * 0.98, -0.82 + up * 2.02, -cos(a) * r * 0.98 + 0.12)
	end
	Sculpt.sheet(head.matte, 24, 12, 0.14, hood, scales({ "C41F42", "EE2F45", "FF5A44" }, 12), "7A0F33")
	local rim = {}
	for i = 0, 8 do
		rim[i + 1] = hood(0, i / 8 * 0.62)
	end
	for i = 8, 0, -1 do
		table.insert(rim, hood(1, i / 8 * 0.62))
	end
	Sculpt.tube(head.matte, rim, function()
		return 0.13
	end, 7, { "FF7A4A", "EE2F45", "EE2F45", "FF7A4A" })
	-- Muzzle with a bridge, nostrils and a row of teeth above the wearer's face.
	Sculpt.tube(
		head.matte,
		Sculpt.curve({ V(0, 0.92, 0.3), V(0, 1.02, -0.5), V(0, 0.9, -1.15), V(0, 0.78, -1.62) }, 10),
		function(t, a)
			return (0.86 - t * 0.34) * (1 + 0.1 * cos(a * 2)) * (if t > 0.95 then 0.82 else 1)
		end,
		14,
		{ "EE2F45", "FF5A44", "FF7A4A" },
		0.52
	)
	for side = -1, 1, 2 do
		Sculpt.ball(head.matte, C(side * 0.27, 1.08, -1.6), V(0.38, 0.32, 0.4), { "EE2F45", "FF7A4A" }, 10)
		Sculpt.ball(head.matte, C(side * 0.28, 1.1, -1.8), V(0.15, 0.13, 0.08), "2B0A1E", 8)
		-- Glowing eyes under heavy brows.
		Sculpt.ball(
			head.glow,
			C(side * 0.56, 1.3, -0.72) * turn(0, side * -26, side * 12),
			V(0.52, 0.4, 0.3),
			{ "FF9A1F", "FFE93F", "FFFBC4" },
			12
		)
		Sculpt.gem(
			head.matte,
			C(side * 0.59, 1.12, -0.88) * turn(0, side * -26, 0),
			0.36,
			0.11,
			0.08,
			0.5,
			4,
			"1A0616",
			"1A0616"
		)
		Sculpt.tube(
			head.matte,
			Sculpt.curve({ V(side * 0.2, 1.3, -1), V(side * 0.52, 1.56, -0.86), V(side * 0.94, 1.66, -0.4) }, 7),
			function(t)
				return 0.06 + sin(t * pi) * 0.1
			end,
			7,
			{ "B3183F", "7A0F33" }
		)
		-- Ridged horns.
		local horn = Sculpt.curve({
			V(side * 0.52, 1.3, 0.1),
			V(side * 0.82, 1.85, 0.5),
			V(side * 1.02, 2.35, 1.15),
			V(side * 0.92, 2.95, 1.55),
		}, 18)
		Sculpt.tube(head.metal, horn, function(t)
			return 0.27 * (1 - t) ^ 0.8 + 0.012 + (if t < 0.8 then math.abs(sin(t * 34)) * 0.03 else 0)
		end, 10, { "D98A1F", "FFC845", "FFF6D0" })
		-- Ear fins, one skin for each paint.
		for i = 0, 2 do
			local root, tone = V(side * 0.92, 0.62 - i * 0.42, 0.15), rainbow[i * 2 + 1]
			local far = V(side * (2.05 - i * 0.28), 1.1 - i * 0.62, 0.85)
			Sculpt.sheet(head.matte, 5, 5, 0.06, function(u, v)
				local low = root + V(0, -0.44 * u, 0.1 * u)
				return low:Lerp(far + V(side * -0.42 * u, -0.5 * u, 0.1), v) + V(0, 0, sin(u * pi) * 0.1 * v)
			end, { "B3183F", tone, tone })
			Sculpt.tube(
				head.metal,
				{ root, root:Lerp(far, 0.5) + V(0, 0.05, 0), far + V(side * 0.08, 0.04, 0.03) },
				taper(0.075),
				6,
				"FFC845"
			)
		end
		for i = 0, 3 do
			local at = V(side * (0.16 + i * 0.15), 0.6 + i * 0.03, -1.6 + i * i * 0.08)
			cone(head.matte, C(at) * turn(180, 0, 0), if i == 1 then 0.36 else 0.24, 0.17, "FFFDF0", 6)
		end
	end
	-- Mane of paint flames from brow to neck.
	for i = 0, 6 do
		local a = rad(-10 + i * 25)
		local spot = V(0, 0.2 + cos(a) * 1.08, 0.14 + sin(a) * 1.06)
		local out = V(0, cos(a), sin(a))
		local long = 0.95 - math.abs(i - 2) * 0.09
		Sculpt.tube(
			head.glow,
			Sculpt.curve(
				{ spot, spot + out * long * 0.5 + V(0, 0.02, 0.16), spot + out * long * 0.8 + V(0, 0.05, 0.52) },
				7
			),
			function(t)
				return 0.21 * (1 - t) ^ 0.7 + 0.01
			end,
			7,
			{ rainbow[i + 1], rainbow[i + 1], rainbow[(i + 1) % 7 + 1] },
			1.5
		)
	end

	-- A rounded, scaly body with belly plates.
	Sculpt.lathe(body.matte, C(), {
		{ 1.02, 0.5 },
		{ 0.9, 0.86, 0.75 },
		{ 0.68, 1.1, 0.66 },
		{ 0.36, 1.16, 0.66 },
		{ 0.04, 1.1, 0.68 },
		{ -0.28, 1.04, 0.72 },
		{ -0.6, 1.04, 0.74 },
		{ -0.92, 1.06, 0.72 },
		{ -1.2, 0.98, 0.68 },
		{ -1.36, 0.7, 0.66 },
	}, 24, scales(scarlet, 9))
	for i = 0, 5 do
		local y = 0.66 - i * 0.34
		local span = 0.6 - math.abs(i - 1.5) * 0.05
		Sculpt.sheet(body.matte, 8, 3, 0.09, function(u, v)
			local x = (u - 0.5) * 2 * span
			return V(x, y - v * 0.38 - (1 - (u * 2 - 1) ^ 2) * 0.05, -0.76 - 0.07 * v + x * x * 0.3)
		end, { "FFF3C4", "FFC96A", "F29A3D" })
	end
	for side = -1, 1, 2 do
		-- Layered shoulder scales with horns of paint.
		for i = 2, 0, -1 do
			Sculpt.ball(
				body.matte,
				C(side * (1.12 + i * 0.2), 0.86 - i * 0.18, 0) * turn(0, 0, side * -(16 + i * 14)),
				V(1.1, 0.52, 1.34 - i * 0.1),
				if i == 1 then { "FFC845", "D98A1F" } else { "FF5A44", "B3183F" },
				14
			)
		end
		for i = 0, 2 do
			local spot = V(side * (0.98 + i * 0.34), 1.02 - i * 0.12, 0.08)
			local way = V(side * (0.35 + i * 0.5), 1, 0.22)
			Sculpt.tube(
				body.glow,
				Sculpt.curve({ spot, spot + way.Unit * 0.45, spot + way.Unit * 0.8 + V(0, 0.08, 0.24) }, 6),
				taper(0.17),
				7,
				{ rainbow[i + 2], rainbow[i + 2], rainbow[i + 3] }
			)
		end
	end
	-- One long tail with spikes that ends in a loaded brush.
	local tail = set.on("torso", "wag", V(0, -0.95, 0.5), 1)
	local path = Sculpt.curve({
		V(0, -0.85, 0.35),
		V(0, -1.5, 1.1),
		V(0.25, -2.25, 2),
		V(0.5, -2.35, 3),
		V(0.35, -1.7, 3.85),
		V(-0.05, -0.85, 4.25),
	}, 26)
	Sculpt.tube(
		tail.matte,
		path,
		function(t)
			return 0.62 * (1 - t) ^ 0.75 + 0.14
		end,
		12,
		function(t, a)
			local dark = (math.floor(t * 26 + 0.5) + math.floor(a * 12 + 0.5)) % 2 == 0
			local tone = mix(scarlet, t)
			return if dark then tone:Lerp(Color3.fromHex("7A0F33"), 0.35) else tone
		end
	)
	for i = 2, 22, 2 do
		local spot = path[i]
		local way = (path[i + 1] - path[i - 1]).Unit
		local up = (V(0, 1, 0) - way * way.Y).Unit
		local t = i / 26
		local out = 0.56 * (1 - t) ^ 0.75 + 0.1
		local long = 0.62 - t * 0.28
		local tone = rainbow[(i // 2 - 1) % 7 + 1]
		Sculpt.tube(
			tail.glow,
			Sculpt.curve(
				{ spot + up * out, spot + up * (out + long * 0.6) + way * 0.1, spot + up * (out + long) + way * 0.34 },
				5
			),
			taper(0.16),
			6,
			{ tone, tone, "FFE27A" }
		)
	end
	local tip = aim(path[27], path[27] - path[25])
	Sculpt.lathe(
		tail.metal,
		tip,
		{ { -0.1, 0.2 }, { 0, 0.27 }, { 0.1, 0.24 }, { 0.2, 0.28 }, { 0.42, 0.33 }, { 0.48, 0.28 } },
		14,
		{ "D98A1F", "FFE9A0", "FFC845" }
	)
	Sculpt.lathe(
		tail.glow,
		tip,
		{ { 0.44, 0.27 }, { 0.75, 0.46 }, { 1.1, 0.5 }, { 1.45, 0.34 }, { 1.75, 0.14 }, { 1.98, 0.01 } },
		14,
		function(t, a)
			return mix({ "FFC23A", "FF9A1F", "FF6A2B", "F0304A" }, t + sin(a * pi * 12) * 0.06)
		end
	)

	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.matte, scales({ "FF5A44", "C41F42" }, 5))
	limb(leg.matte, scales({ "EE2F45", "B3183F" }, 5), 0.03)
	-- Overlapping plates and golden bands break up the red limbs.
	for i = 0, 2 do
		Sculpt.ball(
			cuff.matte,
			C(0, 0.3 - i * 0.27, -0.42) * turn(-16, 0, 0),
			V(0.8 - i * 0.06, 0.4, 0.34),
			if i == 1 then { "D98A1F", "FFC845" } else { "8F1238", "FF7A4A" },
			10
		)
		Sculpt.ball(
			shin.matte,
			C(0, 0.3 - i * 0.29, -0.43) * turn(-16, 0, 0),
			V(0.82 - i * 0.07, 0.42, 0.3),
			{ "F29A3D", "FFF3C4" },
			10
		)
		-- Fins of paint along the outside.
		cone(cuff.wet, C(0, 0.32 - i * 0.3, 0.44) * turn(58, 0, 0), 0.62 - i * 0.1, 0.34, rainbow[i + 3], 6)
		cone(shin.wet, C(0, 0.3 - i * 0.3, 0.44) * turn(58, 0, 0), 0.5 - i * 0.08, 0.3, rainbow[i + 4], 6)
	end
	ring(cuff.metal, C(0, -0.47, 0), 0.54, 0.09, { "D98A1F", "FFE9A0", "D98A1F" }, 1, 16)
	Sculpt.ball(hand.matte, C(0, 0.1, 0), V(1.14, 1.7, 1.14), { "B3183F", "EE2F45" }, 12)
	claws(hand.metal, C(0, -0.4, -0.28) * turn(180, 0, 0), 1.5, 0.32, 0.32)
	Sculpt.ball(foot.matte, C(0, 0.12, -0.2), V(1.3, 1.9, 1.7), { "8F1238", "EE2F45" }, 12)
	claws(foot.metal, C(0, -0.1, -0.9) * turn(-86, 0, 0), 0.42, 0.36, 0.38)
	return set.pieces
end

local function dragonWings(): { Piece }
	local set = studio()
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.24, 0.4, 0.3), side)
		local function at(x: number, y: number, z: number): Vector3
			return V(side * x, y, z)
		end
		local root, elbow, wrist = at(0.25, 0.4, 0.25), at(1.35, 2, 0.8), at(2.75, 3.35, 0.75)
		Sculpt.tube(
			wing.matte,
			Sculpt.curve({ root, at(0.75, 1.3, 0.6), elbow, at(2, 2.85, 0.9), wrist }, 16),
			function(t)
				return 0.27 - t * 0.12 + (if math.abs(t - 0.5) < 0.09 then 0.07 else 0)
			end,
			9,
			scales({ "EE2F45", "B3183F" }, 16)
		)
		Sculpt.tube(
			wing.metal,
			Sculpt.curve({ wrist, wrist + at(0.05, 0.5, -0.05), wrist + at(0.35, 1.05, 0.12) }, 7),
			taper(0.2),
			8,
			{ "D98A1F", "FFC845", "FFF6D0" }
		)
		Sculpt.ball(wing.metal, C(elbow), V(0.5, 0.5, 0.5), "FFC845", 10)
		local tips = {
			at(6, 4.35, 1.5),
			at(6.5, 2.35, 1.7),
			at(5.8, 0.4, 1.75),
			at(4.3, -1.05, 1.6),
			at(2.5, -1.75, 1.25),
			at(0.7, -1.35, 0.7),
		}
		local froms = { wrist, wrist, wrist, wrist, elbow, root }
		local function bone(i: number, v: number): Vector3
			local a, b = froms[i], tips[i]
			-- Fingers bow a little, like ribs of an umbrella.
			return a:Lerp(b, v) + V(0, sin(v * pi) * 0.3, -sin(v * pi) * 0.28)
		end
		for i = 1, 6 do
			local path = {}
			for k = 0, 8 do
				path[k + 1] = bone(i, k / 8)
			end
			Sculpt.tube(wing.matte, path, taper(0.1, 0.03), 6, { "8F1238", "C41F42" })
			Sculpt.tube(wing.metal, { tips[i], tips[i] + (tips[i] - path[8]).Unit * 0.36 }, taper(0.09), 6, "FFE9A0")
		end
		for i = 1, 5 do
			local tone = rainbow[i]
			local after = rainbow[i + 1]
			local function skin(u: number, v: number): Vector3
				local cut = 1 - sin(u * pi) ^ 1.3 * 0.24
				local a, b = bone(i, v * cut), bone(i + 1, v * cut)
				return a:Lerp(b, u) + V(0, 0, sin(u * pi) * sin(math.min(v, 0.92) * pi) * 0.5)
			end
			local first, last = Color3.fromHex(tone), Color3.fromHex(after)
			local deep, light = Color3.fromHex("8F1238"), Color3.fromHex("FFFFFF")
			Sculpt.sheet(wing.matte, 7, 9, 0.05, skin, function(v, u)
				local paint = first:Lerp(last, u * 0.7)
				return if v < 0.45 then deep:Lerp(paint, v / 0.45) else paint:Lerp(light, (v - 0.45) * 0.42)
			end)
			-- Wet paint gathers along the hem and drips.
			local hem = {}
			for k = 0, 10 do
				hem[k + 1] = skin(k / 10, 1)
			end
			Sculpt.tube(wing.glow, hem, function(t)
				return 0.05 + math.abs(sin(t * pi * 3)) * 0.05
			end, 6, { tone, after })
			for k, u in ipairs({ 0.3, 0.52, 0.74 }) do
				local spot = skin(u, 1)
				local long = 0.55 + (k * 7 + i * 3) % 4 * 0.16
				drop(wing.glow, C(spot - V(0, long * 0.42, 0)), long, 0.24, { tone, after, "FFFFFF" })
			end
		end
	end
	return set.pieces
end

-- Crystal prism -------------------------------------------------------------------------------------

local frost = { "5AB8FF", "7C7BFF", "C06BFF", "FF7FD6", "6FF0FF" }

local function crystalOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	local gown = set.on("torso", nil, nil, nil, -0.66)
	-- Long flowing hair that turns from ice to lilac to pink.
	local locks = { "D9ECFF", "9CCBFA", "8F88F5", "E070D0" }
	Sculpt.lathe(
		head.matte,
		C(0, 0.1, 0.1),
		{
			{ -0.62, 0.62 },
			{ -0.3, 0.86 },
			{ 0.1, 0.9 },
			{ 0.42, 0.82 },
			{ 0.66, 0.56 },
			{ 0.76, 0.24 },
			{ 0.78, 0.01 },
		},
		20,
		function(t)
			return mix({ "9CCBFA", "BFDDFB", "E4F2FF" }, t)
		end,
		function(t, a)
			-- Leaves the face free.
			local front = math.max(0, cos(a))
			return if t < 0.6 then 1 - front ^ 1.5 * 0.55 else 1, 0
		end
	)
	for i = 0, 12 do
		local a = rad(66 + i * 19)
		local x, z = sin(a), -cos(a)
		local long = 2.5 + sin(i * 2.3) * 0.35 + (1 - math.abs(i - 6) / 6) * 0.7
		local sway = sin(i * 1.7) * 0.22
		local flow = Sculpt.curve({
			V(x * 0.5, 0.72, z * 0.5 + 0.1),
			V(x * 0.96, 0.2, z * 0.92 + 0.12),
			V(x * 1.05 + sway * 0.4, -0.75, z * 1.02 + 0.32),
			V(x * 1.16 - sway, -long * 0.62, z * 1.05 + 0.62),
			V(x * 1.3 + sway * 1.6, -long, z * 1.1 + 0.72),
		}, 12)
		Sculpt.tube(head.matte, flow, function(t)
			return 0.27 * sin(math.clamp(t * 0.8 + 0.24, 0, 1) * pi) ^ 0.7 + 0.012
		end, 7, locks, 0.55)
	end
	for i = -2, 2 do
		local x = i * 0.27
		Sculpt.tube(
			head.matte,
			Sculpt.curve({
				V(x * 0.5, 0.86, -0.3),
				V(x * 1.1 + 0.08, 0.7, -0.78),
				V(x * 1.5 + 0.1, 0.32 - math.abs(i) * 0.12, -0.84),
				V(x * 1.75 + 0.04, 0.2 - math.abs(i) * 0.3, -0.76),
			}, 8),
			function(t)
				return 0.2 * (1 - t) ^ 0.6 + 0.01
			end,
			7,
			{ "E4F2FF", "BFDDFB", "9AA8F5" },
			0.6
		)
	end
	-- A floating crown of cut stones on a thin silver band.
	local crown = set.on("head", "spin", V(0, 1.1, 0), 1)
	ring(crown.metal, C(0, 1.02, 0), 0.74, 0.045, "FFD75E")
	for i = 0, 8 do
		local big = i % 3 == 0
		local at = C(0, 1.02, 0) * turn(0, i * 40, 0) * C(0, 0, -0.76) * turn(12, 0, 0)
		Sculpt.gem(
			crown.gem,
			at,
			if big then 1.25 else 0.72,
			if big then 0.36 else 0.26,
			0.24,
			0.4,
			6,
			frost[i % 5 + 1],
			frost[(i + 1) % 5 + 1]
		)
	end

	-- Bodice, choker and a bell skirt with stone petals over it.
	Sculpt.lathe(
		body.matte,
		C(),
		{
			{ 1.02, 0.4 },
			{ 0.88, 0.76, 0.72 },
			{ 0.66, 1, 0.6 },
			{ 0.3, 1.02, 0.62 },
			{ -0.15, 0.86, 0.64 },
			{ -0.55, 0.72, 0.7 },
			{ -0.8, 0.8, 0.74 },
		},
		24,
		function(t, a)
			local pleat = 0.5 + 0.5 * cos(a * pi * 2 * 12)
			return mix({ "E9EEFF", "B9C6FA", "7F7FF0", "5A48D8" }, t):Lerp(Color3.fromHex("FFFFFF"), pleat * 0.16)
		end
	)
	ring(body.metal, C(0, -0.62, 0), 0.76, 0.075, { "FFD75E", "FFF0B8", "FFD75E" }, 0.74)
	Sculpt.gem(body.gem, C(0, -0.24, -0.66), 1, 0.46, 0.3, 0.55, 6, "E0359F", "FF8FDA")
	for side = -1, 1, 2 do
		Sculpt.gem(
			body.glow,
			C(side * 0.05, 0.28, -0.66) * turn(0, 0, side * -52),
			0.72,
			0.24,
			0.2,
			0.5,
			6,
			"2F7DE8",
			"6FD8FF"
		)
	end
	local function bell(u: number, v: number): Vector3
		local a = u * pi * 2
		local r = 0.78 + sin(v * pi / 2) ^ 1.2 * 1 + cos(a * 12) * 0.07 * v
		return V(sin(a) * r, -0.68 - v * 2.08, -cos(a) * r * 0.86)
	end
	Sculpt.sheet(gown.matte, 36, 8, 0.06, bell, function(v, u)
		return mix({ "5A48D8", "6F78EE", "7FB0F5", "B79CF5", "F08FE0" }, v + cos(u * pi * 24) * 0.05)
	end, "B9A6FF")
	local hem = {}
	for i = 0, 48 do
		hem[i + 1] = bell(i / 48, 1)
	end
	Sculpt.tube(gown.glow, hem, function()
		return 0.05
	end, 5, { "5AB8FF", "FF7FD6", "5AB8FF" })
	for i = 0, 9 do
		local a = i * 36 + 18
		local tall = i % 2 == 0
		local at = C(0, -0.62, 0) * turn(0, a, 0) * C(0, 0, -0.82) * turn(180, 0, 0) * turn(27, 0, 0)
		Sculpt.gem(
			gown.gem,
			at,
			if tall then 2.1 else 1.45,
			0.74,
			0.22,
			0.62,
			6,
			frost[i % 5 + 1],
			frost[(i + 2) % 5 + 1]
		)
	end
	-- Shoulders grow into clusters.
	for side = -1, 1, 2 do
		Sculpt.ball(body.matte, C(side * 1.2, 0.76, 0), V(1.12, 0.8, 1.16), { "6F78EE", "C8D6FF" }, 14)
		local cluster = {
			{ 0.86, 0.1, 10, 1.5 },
			{ 1.14, -0.16, 30, 1.85 },
			{ 1.36, 0.2, 56, 1.4 },
			{ 1.05, 0.36, 18, 1.1 },
			{ 1.5, -0.2, 78, 0.95 },
		}
		for i, stone in ipairs(cluster) do
			local at = C(side * stone[1], 0.86 - (i - 1) % 3 * 0.06, stone[2])
				* turn(stone[2] * 40, 0, side * -stone[3])
			Sculpt.gem(
				if i % 2 == 0 then body.glow else body.gem,
				at,
				stone[4],
				0.44,
				0.38,
				0.5,
				6,
				frost[(i + 1) % 5 + 1],
				frost[i % 5 + 1]
			)
		end
	end
	-- A clear veil trails behind.
	local veil = set.on("torso", "sway", V(0, 0.7, 0.6), 1, 0.7)
	Sculpt.sheet(veil.glass, 14, 8, 0.05, function(u, v)
		local x = (u - 0.5) * 2
		return V(x * (0.9 + v * 0.9), 0.7 - v * 3.3, 1 + v * 1.05 + cos(x * pi * 3) * 0.12 * v - x * x * 0.3)
	end, { "8FB8F5", "7FC8F5", "A98BF0", "F07FD0" })

	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.matte, { "7F6BEE", "5F4BD6" })
	-- Gauntlets of cut stone over long gloves.
	Sculpt.lathe(
		cuff.matte,
		C(),
		{ { 0.3, 0.5 }, { 0.26, 0.58 }, { 0, 0.56 }, { -0.5, 0.52 } },
		16,
		{ "FFC2EE", "F08FE0", "B79CF5" }
	)
	ring(cuff.metal, C(0, 0.28, 0), 0.57, 0.06, "FFD75E", 1, 16)
	for i = 0, 2 do
		Sculpt.gem(
			cuff.gem,
			turn(0, i * 60 - 60, 0) * C(0, -0.34, -0.5),
			0.8,
			0.36,
			0.2,
			0.55,
			6,
			frost[i + 1],
			"BDF3FF"
		)
	end
	Sculpt.ball(hand.matte, C(), V(1, 1.6, 1), { "B79CF5", "F08FE0" }, 12)
	limb(leg.matte, { "4B3BC0", "3F2FA8" })
	Sculpt.lathe(
		shin.matte,
		C(),
		{ { 0.3, 0.52 }, { 0.26, 0.6 }, { 0, 0.57 }, { -0.54, 0.56 } },
		16,
		{ "8FD8FF", "5AA8F5", "5F4BD6" }
	)
	ring(shin.metal, C(0, 0.28, 0), 0.59, 0.06, "FFD75E", 1, 16)
	Sculpt.gem(shin.gem, C(0, -0.24, -0.56), 0.72, 0.42, 0.22, 0.55, 6, "E0359F", "FFB0E8")
	Sculpt.ball(foot.gem, C(0, 0.1, -0.1), V(1.1, 1.7, 1.3), { "4B3BD0", "6FD8FF" }, 9)
	return set.pieces
end

local function crystalWings(): { Piece }
	local set = studio()
	local core = set.on("back")
	Sculpt.gem(core.glow, C(0, -0.7, 0.55), 2.3, 0.7, 0.42, 0.55, 6, "5AB8FF", "FF7FD6")
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.24, 0.4, 0.3), side)
		local shards = set.on("back", "hover", V(side * 0.24, 0.4, 0.3), side)
		for i = 0, 6 do
			local long = ({ 4.9, 4.6, 4, 3.3, 2.6, 2, 1.5 })[i + 1]
			local out = 1 - i / 6
			local at = C(side * (0.55 + out * 1.15), 0.3 + out * 1.2, 0.62 + i % 2 * 0.1)
				* turn(0, side * 16, side * -(20 + i * 20))
			Sculpt.gem(wing.gem, at, long, 0.92 - i * 0.05, 0.42, 0.6, 6, frost[i % 5 + 1], frost[(i + 1) % 5 + 1])
			Sculpt.gem(wing.glow, at * C(0, long * 0.12, 0.17), long * 0.72, 0.2, 0.26, 0.6, 4, "7FDCFF", "E8B0FF")
			-- A second fan of small stones fills the gaps.
			if i < 6 then
				local small = C(side * (0.6 + out * 0.9), 0.35 + out * 0.95, 0.84)
					* turn(0, side * 16, side * -(30 + i * 20))
				Sculpt.gem(
					wing.glow,
					small,
					long * 0.42,
					0.4,
					0.24,
					0.55,
					6,
					frost[(i + 2) % 5 + 1],
					frost[(i + 3) % 5 + 1]
				)
			end
			Sculpt.gem(
				shards.glow,
				at * C(0, long + 0.25, 0),
				0.6 - i * 0.03,
				0.22,
				0.2,
				0.5,
				4,
				frost[(i + 3) % 5 + 1],
				"FFFFFF"
			)
			Sculpt.gem(
				shards.gem,
				at * C(side * 0.42, long * 0.86, 0.1) * turn(0, 0, side * -14),
				0.42,
				0.18,
				0.16,
				0.5,
				4,
				frost[i % 5 + 1],
				"FFFFFF"
			)
		end
		Sculpt.tube(
			wing.metal,
			Sculpt.curve({ V(side * 0.15, 0.1, 0.5), V(side * 0.8, 0.9, 0.7), V(side * 1.7, 1.75, 0.7) }, 10),
			taper(0.17, 0.05),
			7,
			{ "FFFFFF", "C8BFFF" }
		)
	end
	return set.pieces
end

-- Auras ---------------------------------------------------------------------------------------------

-- Hexagonal pencils stand guard over a drawn magic circle.
local function pencilAura(): { Piece }
	local set = studio()
	local guard = set.on("torso", "orbit", V(0, 0, 0), 1)
	for i = 0, 6 do
		local at = turn(0, i * 360 / 7, 0) * C(0, 0.1 + sin(i * 2.1) * 0.35, -2.9) * turn(-8, 0, 16)
		local tone = rainbow[i + 1]
		local lathe = function(clay: any, profile: any, paint: Sculpt.Paint, sides: number)
			local first = #clay.tris + 1
			Sculpt.lathe(clay, at, profile, sides, paint)
			Sculpt.facet(clay, first)
		end
		lathe(guard.matte, { { -0.75, 0.27 }, { 0.8, 0.27 } }, function(_, a)
			return Color3.fromHex(tone):Lerp(Color3.new(1, 1, 1), if math.floor(a * 6 + 0.5) % 2 == 0 then 0.3 else 0)
		end, 6)
		lathe(guard.matte, { { -1.28, 0.1 }, { -0.75, 0.27 } }, { "FFE3B8", "E9B878" }, 6)
		Sculpt.lathe(guard.glow, at, { { -1.56, 0.01 }, { -1.42, 0.06 }, { -1.27, 0.105 } }, 8, tone)
		Sculpt.lathe(
			guard.metal,
			at,
			{ { 0.8, 0.28 }, { 0.86, 0.3 }, { 0.92, 0.27 }, { 0.98, 0.3 }, { 1.06, 0.28 } },
			12,
			"FFD75E"
		)
		Sculpt.lathe(
			guard.matte,
			at,
			{ { 1.05, 0.26 }, { 1.24, 0.27 }, { 1.36, 0.2 }, { 1.4, 0.01 } },
			12,
			{ "FF8FB0", "FFC2D2" }
		)
		star(guard.glow, at * C(0, 0.2, -0.29) * turn(0, 180, 0), 0.32)
	end
	local circle = set.on("floor", "orbit", V(0, 0, 0), -0.5)
	local floor = C(0, -3.02, 0)
	ring(circle.glow, floor, 3.3, 0.05, "8FE9FF", 1, 40)
	ring(circle.glow, floor, 2.95, 0.03, "FFFFFF", 1, 36)
	ring(circle.glow, floor, 1.7, 0.035, "FFE27A", 1, 28)
	for i = 0, 6 do
		local function on(k: number, r: number): Vector3
			local a = k / 7 * pi * 2
			return floor * V(sin(a) * r, 0, -cos(a) * r)
		end
		Sculpt.tube(circle.glow, { on(i, 2.95), on(i + 3, 2.95) }, function()
			return 0.03
		end, 4, rainbow[i + 1])
		star(circle.glow, C(on(i, 3.3)) * turn(-90, 0, i * 30), 0.42)
	end
	return set.pieces
end

-- A splash crown under the feet and three ribbons of paint around the body.
local function swirlAura(): { Piece }
	local set = studio()
	local pool = set.on("floor", "orbit", V(0, 0, 0), 0.35)
	local spikes = 14
	Sculpt.sheet(pool.wet, 84, 7, 0.1, function(u, v)
		local a = u * pi * 2
		local tooth = math.max(0, cos(a * spikes)) ^ 1.6
		local tall = 0.42 + tooth * (0.75 + 0.35 * sin(a * 3))
		local r = 1.75 + v ^ 1.8 * (0.62 + tooth * 0.25)
		return V(sin(a) * r, -3.08 + v ^ 0.8 * tall, -cos(a) * r)
	end, function(v, u)
		local tone = mix({ "FF4D5E", "FF8A2B", "FFD02E", "3FD27F", "2FB4FF", "7A5CFF", "FF5FB0", "FF4D5E" }, u)
		return tone:Lerp(Color3.new(1, 1, 1), v * 0.35)
	end)
	for i = 0, spikes - 1 do
		local a = i / spikes * pi * 2
		local tall = 0.42 + 0.75 + 0.35 * sin(a * 3)
		local lift = 0.18 + i % 3 * 0.2
		local tone = mix({ "FF4D5E", "FF8A2B", "FFD02E", "3FD27F", "2FB4FF", "7A5CFF", "FF5FB0", "FF4D5E" }, i / spikes)
		Sculpt.ball(
			pool.wet,
			C(sin(a) * 2.7, -3.08 + tall + lift, -cos(a) * 2.7),
			V(1, 1, 1) * (0.3 - i % 3 * 0.05),
			function()
				return tone:Lerp(Color3.new(1, 1, 1), 0.25)
			end,
			9
		)
	end
	for loop = 0, 2 do
		local stream = set.on("torso", "orbit", V(0, 0, 0), if loop == 1 then -1.2 else 1.3)
		local way = if loop == 1 then -1 else 1
		local path = {}
		for i = 0, 34 do
			local t = i / 34
			local a = rad(loop * 120 + way * t * 285)
			local r = 1.95 + loop * 0.28 + sin(t * pi) * 0.35
			path[i + 1] = V(sin(a) * r, 0.75 - loop * 1.05 + (t - 0.5) * 1.3 + sin(t * 9) * 0.12, -cos(a) * r)
		end
		local a, b = rainbow[loop * 2 + 1], rainbow[loop * 2 + 2]
		Sculpt.tube(stream.wet, path, function(t, side)
			local swell = 1 + 0.22 * sin(t * 21) + 0.1 * cos(side * 2)
			return (0.34 * math.min(1, t * 9) * (1 - t) ^ 0.75 + 0.012) * swell
		end, 9, { "FFFFFF", a, a, b, b })
		-- Drops that broke away from the head and the tail of the ribbon.
		for k = 1, 5 do
			local at = rad(loop * 120 - way * k * 9)
			local r = 2 + loop * 0.28 + sin(k * 2.2) * 0.22
			Sculpt.ball(
				stream.wet,
				C(sin(at) * r, 0.1 - loop * 1.05 + sin(k * 1.9) * 0.3, -cos(at) * r),
				V(1, 1, 1) * (0.3 - k * 0.04),
				{ a, "FFFFFF" },
				8
			)
		end
	end
	return set.pieces
end

-- A golden sunburst and a full rainbow that rests on two clouds.
local function haloAura(): { Piece }
	local set = studio()
	local back = set.on("torso")
	local centre = C(0, 1, 1.2)
	for i = 0, 5 do
		local path = {}
		for k = 0, 26 do
			local a = rad(-8 + k / 26 * 196)
			path[k + 1] = centre * V(cos(a) * (3.05 - i * 0.24), sin(a) * (3.05 - i * 0.24), i * 0.015)
		end
		Sculpt.tube(back.glow, path, function()
			return 0.135
		end, 7, ({ "FF4D6A", "FF9A3D", "FFE04A", "45DB8A", "45B8FF", "9A6BFF" })[i + 1])
	end
	for side = -1, 1, 2 do
		for i, puff in ipairs({
			{ 0, 0, 1.25 },
			{ 0.62, -0.08, 0.95 },
			{ -0.62, -0.1, 0.98 },
			{ 0.28, 0.4, 0.85 },
			{ -0.3, 0.36, 0.8 },
			{ 0.02, -0.28, 1.05 },
		}) do
			local at = centre * C(side * 2.45 + puff[1], -0.55 + puff[2], 0.02 - i % 2 * 0.12)
			Sculpt.ball(back.matte, at, V(puff[3], puff[3] * 0.86, puff[3] * 0.8), { "C9D8FF", "FFFFFF", "FFFFFF" }, 12)
		end
		star(back.glow, centre * C(side * 2.5, 0.42, -0.5) * turn(0, 180, side * 12), 0.6)
	end
	local rays = set.on("torso", "roll", centre.Position, 1)
	centre = centre * C(0, 0, 0.35)
	local disc = centre * turn(90, 0, 0)
	ring(rays.wet, disc, 1.42, 0.09, { "FFC845", "FFE58A", "FFC845" }, 1, 32)
	ring(rays.wet, disc, 1.2, 0.045, "FFE9A0", 1, 28)
	for i = 0, 15 do
		local at = centre * turn(0, 0, i * 22.5)
		local big = i % 2 == 0
		Sculpt.gem(
			rays.wet,
			at * C(0, 1.46, 0),
			if big then 2.35 else 1.9,
			if big then 0.5 else 0.32,
			0.2,
			0.2,
			4,
			"FFC845",
			"FFE58A"
		)
		if big then
			Sculpt.gem(rays.glow, at * C(0, 3.72, 0), 0.62, 0.3, 0.18, 0.4, 4, "FFD75E", "FFFFFF")
		else
			Sculpt.ball(rays.glow, at * C(0, 1.42, 0), V(0.24, 0.24, 0.24), { "FF7FD6", "FFFFFF" }, 8)
		end
	end
	return set.pieces
end

-- Light, particles and ribbons ----------------------------------------------------------------------

-- Pictures for particles are painted on the device: glint, soft, drop, flame, shard and star.
Show.sparks = {
	galaxy = {
		{
			host = "head",
			at = V(0, 1, 0),
			box = V(3, 1.4, 3),
			look = "glint",
			tones = { "FFFFFF", "FFE27A" },
			rate = 7,
			size = 0.55,
			life = 1,
			speed = 0.3,
		},
		{
			host = "torso",
			at = V(0, -1.9, 0.4),
			box = V(3.4, 1.2, 2.6),
			look = "glint",
			tones = { "8FE9FF", "FF9AE8" },
			rate = 8,
			size = 0.5,
			life = 1.3,
			speed = 0.5,
			rise = 0.8,
		},
	},
	galaxyWings = {
		{
			host = "back",
			at = V(2.4, 1.8, 0.7),
			box = V(3.6, 4, 0.6),
			look = "star",
			tones = { "FFE27A", "FF9AE8" },
			rate = 8,
			size = 0.5,
			life = 1.6,
			speed = 0.4,
			rise = -1.4,
		},
		{
			host = "back",
			at = V(-2.4, 1.8, 0.7),
			box = V(3.6, 4, 0.6),
			look = "star",
			tones = { "BFF6FF", "C08BFF" },
			rate = 8,
			size = 0.5,
			life = 1.6,
			speed = 0.4,
			rise = -1.4,
		},
	},
	dragon = {
		{
			host = "head",
			at = V(0, 0.95, -1.9),
			box = V(0.5, 0.1, 0.1),
			look = "flame",
			tones = { "FFE04A", "FF4D2E" },
			rate = 9,
			size = 0.6,
			life = 0.6,
			speed = 1.4,
			rise = 2.4,
		},
	},
	dragonWings = {
		{
			host = "back",
			at = V(3.6, 0.8, 1.2),
			box = V(4.4, 3, 0.8),
			look = "flame",
			tones = { "FFD02E", "FF4D5E" },
			rate = 9,
			size = 0.7,
			life = 1,
			speed = 0.5,
			rise = 2.2,
		},
		{
			host = "back",
			at = V(-3.6, 0.8, 1.2),
			box = V(4.4, 3, 0.8),
			look = "flame",
			tones = { "FFD02E", "FF4D5E" },
			rate = 9,
			size = 0.7,
			life = 1,
			speed = 0.5,
			rise = 2.2,
		},
	},
	crystal = {
		{
			host = "torso",
			at = V(0, -1.6, 0),
			box = V(4, 2.4, 3.4),
			look = "glint",
			tones = { "FFFFFF", "9CE8FF" },
			rate = 12,
			size = 0.6,
			life = 0.9,
			speed = 0.2,
		},
	},
	crystalWings = {
		{
			host = "back",
			at = V(2.4, 1.6, 0.8),
			box = V(3.6, 4.4, 0.6),
			look = "glint",
			tones = { "FFFFFF", "FFB8EC" },
			rate = 8,
			size = 0.8,
			life = 0.8,
			speed = 0.2,
		},
		{
			host = "back",
			at = V(-2.4, 1.6, 0.8),
			box = V(3.6, 4.4, 0.6),
			look = "shard",
			tones = { "BDF3FF", "C9A6FF" },
			rate = 6,
			size = 0.45,
			life = 1.6,
			speed = 0.5,
			rise = -1.6,
		},
		{
			host = "back",
			at = V(2.4, 1.6, 0.8),
			box = V(3.6, 4.4, 0.6),
			look = "shard",
			tones = { "FFB8EC", "9CE8FF" },
			rate = 6,
			size = 0.45,
			life = 1.6,
			speed = 0.5,
			rise = -1.6,
		},
	},
	pencilAura = {
		{
			host = "floor",
			at = V(0, -2.9, 0),
			box = V(6.2, 0.1, 6.2),
			look = "glint",
			tones = { "8FE9FF", "FFE27A" },
			rate = 16,
			size = 0.5,
			life = 1.4,
			speed = 1.6,
			rise = 1.4,
		},
	},
	swirlAura = {
		{
			host = "floor",
			at = V(0, -2.6, 0),
			box = V(4.6, 0.3, 4.6),
			look = "drop",
			tones = { "FFE04A", "FF4D9E" },
			rate = 12,
			size = 0.36,
			life = 0.9,
			speed = 5,
			rise = -9,
		},
		{
			host = "floor",
			at = V(0, -2.6, 0),
			box = V(4.6, 0.3, 4.6),
			look = "drop",
			tones = { "3FE0A0", "3F9CFF" },
			rate = 12,
			size = 0.36,
			life = 0.9,
			speed = 5,
			rise = -9,
		},
	},
	haloAura = {
		{
			host = "torso",
			at = V(0, 2.2, 1.4),
			box = V(6, 4, 0.4),
			look = "glint",
			tones = { "FFFFFF", "FFE27A" },
			rate = 14,
			size = 0.8,
			life = 0.9,
			speed = 0.2,
		},
		{
			host = "torso",
			at = V(0, 1, 1.9),
			look = "soft",
			tones = { "FFF0B0", "FFC845" },
			rate = 3,
			size = 5,
			life = 1.4,
			speed = 0,
			locked = true,
		},
	},
} :: { [string]: { Spark } }

export type Ribbon = { motion: string, side: number, a: Vector3, b: Vector3, tones: { string }, life: number }

local pencils: { Ribbon } = {}
for i = 0, 6 do
	local at = turn(0, i * 360 / 7, 0) * C(0, 0.1 + sin(i * 2.1) * 0.35, -2.9) * turn(-8, 0, 16)
	table.insert(pencils, {
		motion = "orbit",
		side = 1,
		a = at * V(0, -1.5, 0),
		b = at * V(0, -1.15, 0),
		tones = { rainbow[i + 1], rainbow[i + 1] },
		life = 0.75,
	})
end
Show.ribbons = {
	galaxyWings = {
		{
			motion = "flap",
			side = 1,
			a = V(4.2, 5.6, 0.5),
			b = V(4, 5, 0.5),
			tones = { "FFE27A", "FF7AD9" },
			life = 0.7,
		},
		{
			motion = "flap",
			side = -1,
			a = V(-4.2, 5.6, 0.5),
			b = V(-4, 5, 0.5),
			tones = { "FFE27A", "FF7AD9" },
			life = 0.7,
		},
	},
	dragonWings = {
		{
			motion = "flap",
			side = 1,
			a = V(6, 4.35, 1.5),
			b = V(5.7, 3.9, 1.5),
			tones = { "FFD02E", "FF4D5E" },
			life = 0.6,
		},
		{
			motion = "flap",
			side = -1,
			a = V(-6, 4.35, 1.5),
			b = V(-5.7, 3.9, 1.5),
			tones = { "FFD02E", "FF4D5E" },
			life = 0.6,
		},
	},
	crystalWings = {
		{
			motion = "flap",
			side = 1,
			a = V(3.4, 6, 0.5),
			b = V(3.2, 5.4, 0.5),
			tones = { "BDF3FF", "FF7FD6" },
			life = 0.7,
		},
		{
			motion = "flap",
			side = -1,
			a = V(-3.4, 6, 0.5),
			b = V(-3.2, 5.4, 0.5),
			tones = { "BDF3FF", "FF7FD6" },
			life = 0.7,
		},
	},
	pencilAura = pencils,
} :: { [string]: { Ribbon } }

-- Catalogue -----------------------------------------------------------------------------------------

Show.build = {
	galaxy = galaxyOutfit,
	dragon = dragonOutfit,
	crystal = crystalOutfit,
	galaxyWings = galaxyWings,
	dragonWings = dragonWings,
	crystalWings = crystalWings,
	pencilAura = pencilAura,
	swirlAura = swirlAura,
	haloAura = haloAura,
} :: { [string]: () -> { Piece } }

return Show
