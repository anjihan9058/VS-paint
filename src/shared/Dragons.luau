--!strict
-- More dragons: ice, thunder, the golden king, a baby and one that circles. Rules as in Showpieces.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Kit = require(if script then script.Parent.ShowKit else "./ShowKit")
local Dragons = {}
local V, C, V2 = Vector3.new, CFrame.new, Vector2.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local mix = Sculpt.mix

type Piece = Kit.Piece

local rainbow, turn, aim, studio = Kit.rainbow, Kit.turn, Kit.aim, Kit.studio
local ring, cone, drop, limb, star = Kit.ring, Kit.cone, Kit.drop, Kit.limb, Kit.star
local eye, flat, taper = Kit.eye, Kit.flat, Kit.taper

-- Alternating light and dark corners read as scales.
local function scales(stops: { string }, dark: string, count: number, around: number?): (number, number) -> Color3
	local shade = Color3.fromHex(dark)
	return function(t, a)
		local odd = (math.floor(t * count + 0.5) + math.floor(a * (around or 24) + 0.5)) % 2 == 0
		local tone = mix(stops, t)
		return if odd then tone else tone:Lerp(shade, 0.38)
	end
end

type Look = {
	skin: { string },
	dark: string,
	light: string,
	belly: { string },
	horn: { string },
	eye: { string },
	claw: { string },
	-- Material of the big surfaces.
	coat: string,
}

local function claws(clay: any, at: CFrame, long: number, wide: number, spread: number, tones: { string })
	for i = -1, 1 do
		cone(clay, at * C(i * spread, 0, 0) * turn(0, 0, i * -10), long, wide, tones, 6)
	end
end

-- Hood, muzzle, teeth and eyes. Horns, manes and ears are up to each dragon.
local function hood(head: any, look: Look)
	local coat = head[look.coat]
	local function shell(u: number, v: number): Vector3
		local open = 46 * (1 - v ^ 4)
		local a = rad(open + u * (360 - open * 2))
		local up = sin(v * pi / 2)
		local r = 1.02 * cos(math.max(0, v - 0.35) / 0.65 * pi / 2) ^ 0.6
		return V(sin(a) * r * 0.98, -0.82 + up * 2.02, -cos(a) * r * 0.98 + 0.12)
	end
	Sculpt.sheet(coat, 24, 12, 0.14, shell, scales(look.skin, look.dark, 12), look.dark)
	local rim = {}
	for i = 0, 8 do
		rim[i + 1] = shell(0, i / 8 * 0.62)
	end
	for i = 8, 0, -1 do
		table.insert(rim, shell(1, i / 8 * 0.62))
	end
	Sculpt.tube(coat, rim, flat(0.13), 7, { look.light, look.skin[2], look.skin[2], look.light })
	Sculpt.tube(
		coat,
		Sculpt.curve({ V(0, 0.92, 0.3), V(0, 1.02, -0.5), V(0, 0.9, -1.15), V(0, 0.8, -1.66) }, 10),
		function(t, a)
			return (0.88 - t * 0.34) * (1 + 0.1 * cos(a * 2)) * (if t > 0.95 then 0.82 else 1)
		end,
		14,
		{ look.skin[1], look.skin[2], look.light },
		0.52
	)
	for side = -1, 1, 2 do
		Sculpt.ball(coat, C(side * 0.27, 1.1, -1.62), V(0.4, 0.34, 0.42), { look.skin[2], look.light }, 10)
		Sculpt.ball(head.matte, C(side * 0.29, 1.12, -1.82), V(0.16, 0.14, 0.08), look.dark, 8)
		-- Glowing eyes under heavy brows.
		Sculpt.ball(
			head.glow,
			C(side * 0.56, 1.3, -0.74) * turn(0, side * -26, side * 14),
			V(0.56, 0.42, 0.3),
			look.eye,
			12
		)
		Sculpt.gem(
			head.matte,
			C(side * 0.59, 1.1, -0.9) * turn(0, side * -26, 0),
			0.4,
			0.11,
			0.08,
			0.5,
			4,
			"0A0616",
			"0A0616"
		)
		Sculpt.tube(
			coat,
			Sculpt.curve({ V(side * 0.18, 1.32, -1.04), V(side * 0.52, 1.58, -0.88), V(side * 0.98, 1.74, -0.42) }, 7),
			function(t)
				return 0.07 + sin(t * pi) * 0.1
			end,
			7,
			{ look.dark, look.skin[1] }
		)
		for i = 0, 3 do
			cone(
				head.matte,
				C(side * (0.16 + i * 0.15), 0.62 + i * 0.03, -1.63 + i * i * 0.08) * turn(180, 0, 0),
				if i == 1 then 0.4 else 0.25,
				0.17,
				"FFFDF4",
				6
			)
		end
	end
end

-- Chest, belly plates and limbs that every upright dragon shares.
local function trunk(set: any, look: Look)
	local body = set.on("torso")
	Sculpt.lathe(body[look.coat], C(), {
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
	}, 24, scales(look.skin, look.dark, 9))
	for i = 0, 5 do
		local y = 0.66 - i * 0.34
		local span = 0.6 - math.abs(i - 1.5) * 0.05
		Sculpt.sheet(body.matte, 8, 3, 0.09, function(u, v)
			local x = (u - 0.5) * 2 * span
			return V(x, y - v * 0.38 - (1 - (u * 2 - 1) ^ 2) * 0.05, -0.76 - 0.07 * v + x * x * 0.3)
		end, look.belly)
	end
	for side = -1, 1, 2 do
		for i = 2, 0, -1 do
			Sculpt.ball(
				body[look.coat],
				C(side * (1.12 + i * 0.2), 0.86 - i * 0.18, 0) * turn(0, 0, side * -(16 + i * 14)),
				V(1.1, 0.52, 1.34 - i * 0.1),
				if i == 1 then look.horn else { look.light, look.skin[1] },
				14
			)
		end
	end
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm[look.coat], scales({ look.light, look.skin[1] }, look.dark, 5))
	limb(leg[look.coat], scales({ look.skin[2], look.skin[1] }, look.dark, 5), 0.03)
	for i = 0, 2 do
		Sculpt.ball(
			cuff.matte,
			C(0, 0.3 - i * 0.27, -0.42) * turn(-16, 0, 0),
			V(0.8 - i * 0.06, 0.4, 0.34),
			if i == 1 then look.horn else { look.dark, look.light },
			10
		)
		Sculpt.ball(
			shin.matte,
			C(0, 0.3 - i * 0.29, -0.43) * turn(-16, 0, 0),
			V(0.82 - i * 0.07, 0.42, 0.3),
			look.belly,
			10
		)
	end
	ring(cuff.metal, C(0, -0.47, 0), 0.54, 0.09, look.horn, 1, 16)
	Sculpt.ball(hand[look.coat], C(0, 0.1, 0), V(1.14, 1.7, 1.14), { look.skin[1], look.light }, 12)
	claws(hand.metal, C(0, -0.4, -0.28) * turn(180, 0, 0), 1.5, 0.32, 0.32, look.claw)
	Sculpt.ball(foot[look.coat], C(0, 0.12, -0.2), V(1.3, 1.9, 1.7), { look.dark, look.skin[2] }, 12)
	claws(foot.metal, C(0, -0.1, -0.9) * turn(-86, 0, 0), 0.42, 0.36, 0.38, look.claw)
	return body, cuff, shin
end

-- A long tail on its own hinge. Returns its path so that spikes and tips can follow it.
local function tail(set: any, look: Look): (any, { Vector3 }, (number) -> number)
	local wag = set.on("torso", "wag", V(0, -0.95, 0.5), 1)
	local path = Sculpt.curve({
		V(0, -0.85, 0.35),
		V(0, -1.5, 1.1),
		V(0.25, -2.25, 2),
		V(0.5, -2.35, 3),
		V(0.35, -1.7, 3.85),
		V(-0.05, -0.85, 4.25),
	}, 26)
	local function thick(t: number): number
		return 0.62 * (1 - t) ^ 0.75 + 0.14
	end
	Sculpt.tube(wag[look.coat], path, thick, 12, scales(look.skin, look.dark, 26, 12))
	return wag, path, thick
end

-- Calls `action` for spots along the top of a path, with the way out and the way ahead.
local function spine(path: { Vector3 }, step: number, action: (Vector3, Vector3, Vector3, number) -> ())
	for i = 2, #path - 3, step do
		local way = (path[i + 1] - path[i - 1]).Unit
		local up = V(0, 1, 0) - way * way.Y
		if up.Magnitude > 0.1 then
			action(path[i], up.Unit, way, (i - 1) / (#path - 1))
		end
	end
end

-- A zigzag bolt between two points, flat towards `face`.
local function bolt(clay: any, a: Vector3, b: Vector3, wide: number, shift: Vector3, tones: { string })
	local path = { a }
	for i = 1, 3 do
		table.insert(path, a:Lerp(b, i / 4) + shift * (if i % 2 == 1 then 1 else -1))
	end
	table.insert(path, b)
	Sculpt.tube(clay, path, function(t)
		return wide * (1 - t * 0.85)
	end, 5, tones)
end

-- Ice -----------------------------------------------------------------------------------------------

local ice: Look = {
	skin = { "1F6FD8", "3F9CF0", "8FD0FF" },
	dark = "123A9A",
	light = "7CC4FA",
	belly = { "D6EEFF", "A8D4F8", "7AB4F0" },
	horn = { "7CC8FF", "FFFFFF", "BDEBFF" },
	eye = { "FF5FC4", "FFB0EC", "FFFFFF" },
	claw = { "8FD8FF", "FFFFFF" },
	coat = "wet",
}

-- A six-armed snowflake in the XY plane of `at`.
local function flake(clay: any, at: CFrame, wide: number, tones: { string })
	for i = 0, 5 do
		local arm = at * turn(0, 0, i * 60)
		Sculpt.tube(clay, { arm * V(0, 0, 0), arm * V(0, wide * 0.5, 0) }, flat(wide * 0.045), 5, tones)
		for side = -1, 1, 2 do
			Sculpt.tube(
				clay,
				{ arm * V(0, wide * 0.26, 0), arm * V(side * wide * 0.13, wide * 0.4, 0) },
				flat(wide * 0.034),
				4,
				tones
			)
		end
	end
end

local function frostOutfit(): { Piece }
	local set = studio()
	local head = set.on("head")
	hood(head, ice)
	for side = -1, 1, 2 do
		-- Antlers of clear ice.
		local horn = Sculpt.curve({
			V(side * 0.5, 1.35, 0.1),
			V(side * 0.95, 2.0, 0.4),
			V(side * 1.0, 2.75, 0.75),
			V(side * 1.5, 3.45, 0.7),
		}, 12)
		Sculpt.tube(head.gem, horn, function(t)
			return 0.25 * (1 - t) ^ 0.8 + 0.015
		end, 6, { "5AA8FF", "BDEBFF", "FFFFFF" })
		for i, k in ipairs({ 5, 8, 10 }) do
			Sculpt.gem(
				head.gem,
				aim(horn[k], V(side * (if i % 2 == 1 then -0.7 else 1), 0.9, -0.35)),
				0.85 - i * 0.12,
				0.26,
				0.24,
				0.35,
				5,
				"6AB4FF",
				"FFFFFF"
			)
		end
		-- Ear fans, blade by blade.
		for i = 0, 3 do
			local way = V(side * (1 - i * 0.08), 0.75 - i * 0.55, 0.45)
			Sculpt.gem(
				head.gem,
				aim(V(side * 0.92, 0.5 - i * 0.24, 0.2), way),
				1.35 - i * 0.18,
				0.4,
				0.16,
				0.4,
				4,
				({ "4F8CFF", "5AB8FF", "7C8BFF", "B07CFF" })[i + 1],
				"F0FBFF"
			)
		end
	end
	-- A snowy mane, and a snowflake on the forehead.
	for i = 0, 5 do
		local a = rad(-2 + i * 25)
		for side = -1, 1, 2 do
			Sculpt.ball(
				head.matte,
				C(side * 0.26, 0.2 + cos(a) * 1.08, 0.14 + sin(a) * 1.06) * turn(math.deg(a), 0, side * -18),
				V(0.7, 0.62 - i * 0.03, 0.66),
				{ "BFE0FF", "FFFFFF" },
				9
			)
		end
		if i > 0 then
			Sculpt.gem(
				head.gem,
				aim(V(0, 0.2 + cos(a) * 1.15, 0.14 + sin(a) * 1.13), V(0, cos(a), sin(a) + 0.2)),
				1.05 - i * 0.08,
				0.36,
				0.3,
				0.35,
				5,
				"5A9CFF",
				"FFFFFF"
			)
		end
	end
	flake(head.glow, C(0, 1.62, -1.02) * turn(-52, 0, 0), 0.66, { "8FE4FF", "FFFFFF" })

	local body, cuff, shin = trunk(set, ice)
	-- A scarf of fresh snow with a frozen heart.
	for i = 0, 13 do
		local a = i / 14 * pi * 2
		Sculpt.ball(
			body.matte,
			C(sin(a) * 0.9, 0.86 + i % 2 * 0.06, -cos(a) * 0.74),
			V(0.56, 0.48, 0.52),
			{ "BFE0FF", "FFFFFF" },
			9
		)
	end
	Sculpt.gem(body.gem, C(0, -0.12, -0.92), 0.92, 0.56, 0.36, 0.62, 6, "FF5FC4", "FFD0F4")
	ring(body.metal, C(0, 0.32, -0.92) * turn(90, 0, 0), 0.34, 0.055, { "FFFFFF", "A8C8E8", "FFFFFF" }, 1, 16)
	for side = -1, 1, 2 do
		for i = 0, 2 do
			Sculpt.gem(
				body.gem,
				aim(V(side * (0.98 + i * 0.34), 1.0 - i * 0.12, 0.05), V(side * (0.35 + i * 0.5), 1, 0.2)),
				1.25 - i * 0.2,
				0.42,
				0.34,
				0.35,
				5,
				"4F8CFF",
				"FFFFFF"
			)
		end
	end
	for i = 0, 1 do
		Sculpt.gem(cuff.gem, C(0, 0.3 - i * 0.4, 0.4) * turn(52, 0, 0), 0.7, 0.34, 0.26, 0.4, 5, "5AA8FF", "FFFFFF")
		Sculpt.gem(shin.gem, C(0, 0.3 - i * 0.4, 0.4) * turn(52, 0, 0), 0.6, 0.34, 0.26, 0.4, 5, "5AA8FF", "FFFFFF")
	end
	local wag, path, thick = tail(set, ice)
	spine(path, 3, function(spot, up, way, t)
		Sculpt.gem(
			wag.gem,
			aim(spot + up * thick(t) * 0.8, up + way * 0.35),
			0.95 - t * 0.35,
			0.32,
			0.26,
			0.35,
			5,
			"5A9CFF",
			"FFFFFF"
		)
	end)
	-- The tail ends in a frozen star.
	local tip = path[27]
	for i = 0, 6 do
		local a = i / 7 * pi * 2
		Sculpt.gem(
			wag.gem,
			aim(tip, V(cos(a), sin(a) + 0.5, 0.35)),
			1.35 - i % 2 * 0.4,
			0.38,
			0.3,
			0.4,
			5,
			if i % 2 == 0 then "4F8CFF" else "B07CFF",
			"FFFFFF"
		)
	end
	return set.pieces
end

-- Ribs like an umbrella: `bone(i, v)` runs along rib i and `skin(i, u, v)` spans two of them.
local function frame(side: number, tips: { Vector3 }, dip: number)
	local function at(p: Vector3): Vector3
		return V(side * p.X, p.Y, p.Z)
	end
	local root, elbow, wrist = at(V(0.25, 0.4, 0.25)), at(V(1.35, 2, 0.8)), at(V(2.75, 3.35, 0.75))
	local froms = { wrist, wrist, wrist, wrist, elbow, root }
	local function bone(i: number, v: number): Vector3
		return froms[i]:Lerp(at(tips[i]), v) + V(0, sin(v * pi) * 0.3, -sin(v * pi) * 0.28)
	end
	local function skin(i: number, u: number, v: number): Vector3
		local cut = 1 - sin(u * pi) ^ 1.3 * dip
		return bone(i, v * cut):Lerp(bone(i + 1, v * cut), u) + V(0, 0, sin(u * pi) * sin(math.min(v, 0.92) * pi) * 0.5)
	end
	local arm = Sculpt.curve({ root, at(V(0.75, 1.3, 0.6)), elbow, at(V(2, 2.85, 0.9)), wrist }, 16)
	return arm, elbow, wrist, bone, skin
end

local function frostWings(): { Piece }
	local set = studio()
	local tips = {
		V(5.6, 5.3, 1.3),
		V(6.6, 3.1, 1.6),
		V(6.2, 0.9, 1.7),
		V(4.8, -0.9, 1.6),
		V(2.8, -1.8, 1.25),
		V(0.7, -1.4, 0.7),
	}
	local core = set.on("back")
	flake(core.glow, C(0, 0.4, 0.62), 1.7, { "FFFFFF", "8FE4FF" })
	Sculpt.gem(core.gem, C(0, -0.05, 0.6), 0.9, 0.56, 0.34, 0.5, 6, "FF5FC4", "FFE3F8")
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.24, 0.4, 0.3), side)
		local arm, elbow, wrist, bone, skin = frame(side, tips, 0.3)
		Sculpt.tube(wing.wet, arm, function(t)
			return 0.28 - t * 0.12
		end, 9, scales({ "8FD4FF", "FFFFFF" }, "3F7CE0", 16))
		for i, spot in ipairs({ elbow, wrist }) do
			for k = -1, 1 do
				Sculpt.gem(
					wing.gem,
					aim(spot, V(side * (0.2 + k * 0.7), 1, k * 0.2)),
					(if i == 2 then 1.5 else 0.95) - math.abs(k) * 0.4,
					0.4,
					0.32,
					0.35,
					5,
					"4F8CFF",
					"FFFFFF"
				)
			end
		end
		for i = 1, 6 do
			local path = {}
			for k = 0, 8 do
				path[k + 1] = bone(i, k / 8)
			end
			Sculpt.tube(wing.wet, path, taper(0.12, 0.03), 6, { "5AA8FF", "FFFFFF" })
			Sculpt.gem(wing.gem, aim(path[9], path[9] - path[7]), 0.95, 0.32, 0.26, 0.3, 5, "5AB8FF", "FFFFFF")
		end
		local tones = { "2FB4F0", "2F86F0", "3F5CE8", "6A4CE8", "A84CE0", "E85AC8" }
		for i = 1, 5 do
			local first, last = Color3.fromHex(tones[i]), Color3.fromHex(tones[i + 1])
			Sculpt.sheet(wing.gem, 7, 8, 0.05, function(u, v)
				return skin(i, u, v)
			end, function(v, u)
				local frost = math.clamp((v - 0.7) * 1.9, 0, 0.55)
				local shine = if (math.floor(u * 7 + 0.5) + math.floor(v * 8 + 0.5)) % 3 == 0 then 0.16 else 0
				return first:Lerp(last, u):Lerp(Color3.new(1, 1, 1), math.max(frost, shine))
			end)
			-- Icicles along the hem.
			for k = 1, 4 do
				local spot = skin(i, k / 5, 1)
				local long = 0.5 + (k * 7 + i * 3) % 4 * 0.2
				Sculpt.gem(
					wing.gem,
					C(spot + V(0, 0.06, 0)) * turn(180, 0, 0),
					long,
					0.19,
					0.17,
					0.2,
					4,
					"7CC8FF",
					"D6F0FF"
				)
			end
		end
	end
	return set.pieces
end

-- Thunder -------------------------------------------------------------------------------------------

local storm: Look = {
	skin = { "2A1A5E", "3F2690", "5A35C8" },
	dark = "0E0828",
	light = "7A4CF0",
	belly = { "FFF08A", "FFD02E", "FF9A1F" },
	horn = { "FFB01F", "FFF08A", "FFD02E" },
	eye = { "4FF0FF", "BFFBFF", "FFFFFF" },
	claw = { "FFC21F", "FFF6A8" },
	coat = "wet",
}
local spark = { "FFE93F", "FFC21F" }
local volt = { "3FE0FF", "9CF4FF" }

local function stormOutfit(): { Piece }
	local set = studio()
	local head = set.on("head")
	hood(head, storm)
	for side = -1, 1, 2 do
		-- Horns are lightning, frozen half way.
		local path = {
			V(side * 0.48, 1.3, 0.05),
			V(side * 1.0, 1.95, 0.3),
			V(side * 0.72, 2.25, 0.5),
			V(side * 1.42, 2.95, 0.85),
			V(side * 1.12, 3.2, 1.0),
			V(side * 1.75, 4.1, 1.35),
		}
		Sculpt.tube(head.glow, path, function(t)
			return 0.27 * (1 - t) ^ 0.7 + 0.015
		end, 6, { "FF9A1F", "FFC21F", "FFE93F" })
		-- Bat ears with a glowing edge.
		local root = V(side * 0.86, 0.75, 0.2)
		local top, low = V(side * 2.35, 1.75, 0.75), V(side * 1.6, -0.15, 0.6)
		Sculpt.sheet(head.matte, 6, 5, 0.07, function(u, v)
			local far = top:Lerp(low, u)
			return (root + V(0, -0.7 * u, 0)):Lerp(far, v * (1 - sin(u * pi) * 0.34)) + V(0, 0, sin(u * pi) * v * 0.14)
		end, { "3F2690", "8A4CF0", "E07CFF" })
		Sculpt.tube(head.wet, { root, top + V(side * 0.12, 0.08, 0.04) }, taper(0.1), 6, { "2A1A5E", "7A4CF0" })
		-- Sparks jump from the jaw.
		bolt(head.glow, V(side * 0.86, 0.3, -0.72), V(side * 1.35, -0.55, -0.7), 0.09, V(side * 0.14, 0.05, 0), volt)
	end
	-- A mohawk of bolts.
	for i = 0, 6 do
		local a = rad(-14 + i * 25)
		local out = V(0, cos(a), sin(a))
		local spot = V(0, 0.2 + cos(a) * 1.02, 0.14 + sin(a) * 1.0)
		local long = 1.35 - math.abs(i - 2) * 0.14
		local ahead = V(0, -sin(a), cos(a))
		Sculpt.tube(head.glow, {
			spot,
			spot + out * long * 0.45 + ahead * 0.34,
			spot + out * long * 0.5 + ahead * 0.04,
			spot + out * long + ahead * 0.5,
		}, function(t)
			return 0.2 * (1 - t) ^ 0.7 + 0.01
		end, 6, if i % 2 == 0 then spark else volt)
	end
	-- A third eye.
	Sculpt.gem(head.glow, C(0, 1.42, -1.02) * turn(-40, 0, 0), 0.6, 0.26, 0.2, 0.5, 4, "3FE0FF", "D6FCFF")

	local body, cuff, shin = trunk(set, storm)
	for side = -1, 1, 2 do
		for i = 0, 2 do
			local spot = V(side * (0.98 + i * 0.34), 1.0 - i * 0.12, 0.05)
			local way = V(side * (0.4 + i * 0.5), 1, 0.2).Unit
			Sculpt.tube(body.glow, {
				spot,
				spot + way * 0.55 + V(side * 0.12, 0, 0),
				spot + way * 0.6 - V(side * 0.12, 0, 0),
				spot + way * 1.25,
			}, taper(0.16), 6, if i == 1 then volt else spark)
		end
		-- Veins of light over the chest.
		bolt(body.glow, V(side * 0.66, 0.72, -0.66), V(side * 0.86, -0.95, -0.6), 0.055, V(side * 0.12, 0, -0.04), volt)
	end
	local mark = C(0, -0.02, -0.96)
	Sculpt.puff(body.glow, mark, {
		V2(0.12, 0.62),
		V2(-0.34, -0.06),
		V2(-0.05, -0.02),
		V2(-0.16, -0.66),
		V2(0.34, 0.12),
		V2(0.06, 0.1),
		V2(0.3, 0.62),
	}, 0.24, "3FE0FF", "E3FDFF")
	bolt(cuff.glow, V(0.5, 0.45, 0), V(0.5, -0.4, 0.1), 0.06, V(0, 0, 0.14), spark)
	bolt(cuff.glow, V(-0.5, 0.45, 0), V(-0.5, -0.4, 0.1), 0.06, V(0, 0, 0.14), spark)
	bolt(shin.glow, V(0.5, 0.45, 0), V(0.5, -0.4, 0.1), 0.06, V(0, 0, 0.14), volt)
	bolt(shin.glow, V(-0.5, 0.45, 0), V(-0.5, -0.4, 0.1), 0.06, V(0, 0, 0.14), volt)
	local wag, path, thick = tail(set, storm)
	spine(path, 3, function(spot, up, way, t)
		local base = spot + up * thick(t) * 0.8
		local long = 0.95 - t * 0.3
		Sculpt.tube(wag.glow, {
			base,
			base + up * long * 0.5 + way * 0.24,
			base + up * long * 0.52,
			base + up * long + way * 0.34,
		}, taper(0.14), 5, spark)
	end)
	-- A thunderbolt for a tail tip.
	local tip = aim(path[27], V(-0.3, 1, 0.35))
	Sculpt.puff(wag.glow, tip * C(0, 0.95, 0) * turn(0, 90, 0), {
		V2(0.1, -1.15),
		V2(-0.62, 0.1),
		V2(-0.16, 0.06),
		V2(-0.36, 1.25),
		V2(0.66, -0.12),
		V2(0.16, -0.08),
		V2(0.42, -1.05),
	}, 0.42, "FFC21F", "FFF27A")
	return set.pieces
end

local function stormWings(): { Piece }
	local set = studio()
	local tips = {
		V(5.2, 5.9, 1.2),
		V(7.2, 3.7, 1.7),
		V(6.3, 1.0, 1.8),
		V(5.0, -1.1, 1.6),
		V(2.7, -1.9, 1.25),
		V(0.7, -1.4, 0.7),
	}
	for side = -1, 1, 2 do
		local wing = set.on("back", "flap", V(side * 0.24, 0.4, 0.3), side)
		local arm, elbow, wrist, bone, skin = frame(side, tips, 0.4)
		Sculpt.tube(wing.wet, arm, function(t)
			return 0.3 - t * 0.12
		end, 9, scales({ "3F2690", "7A4CF0" }, "0E0828", 16))
		for i, spot in ipairs({ elbow, wrist }) do
			Sculpt.tube(wing.glow, {
				spot,
				spot + V(side * 0.35, 0.6, 0),
				spot + V(side * 0.02, 0.66, 0),
				spot + V(side * 0.4, if i == 2 then 1.7 else 1.15, 0.1),
			}, taper(0.17), 6, spark)
		end
		for i = 1, 6 do
			local path = {}
			for k = 0, 8 do
				path[k + 1] = bone(i, k / 8)
			end
			Sculpt.tube(wing.wet, path, taper(0.12, 0.03), 6, { "2A1A5E", "8A4CF0" })
			local out = (path[9] - path[7]).Unit
			Sculpt.tube(wing.glow, {
				path[9],
				path[9] + out * 0.4 + V(0, 0.16, 0),
				path[9] + out * 0.45 - V(0, 0.08, 0),
				path[9] + out * 0.95,
			}, taper(0.1), 5, spark)
		end
		for i = 1, 5 do
			local deep, glow = Color3.fromHex("1A0F45"), Color3.fromHex(if i % 2 == 0 then "B04CFF" else "5A4CFF")
			Sculpt.sheet(wing.matte, 7, 8, 0.05, function(u, v)
				return skin(i, u, v)
			end, function(v, u)
				return deep:Lerp(glow, math.clamp(v * 1.05 + math.abs(u - 0.5) * 0.3, 0, 1) ^ 1.5)
			end)
			-- Every sail has one bolt through it and a charged hem.
			local vein = {}
			for k = 0, 6 do
				local v = 0.12 + k / 6 * 0.8
				vein[k + 1] = skin(i, 0.5 + (if k % 2 == 0 then 0.17 else -0.17) * v, v)
			end
			Sculpt.tube(wing.glow, vein, function(t)
				return 0.03 + t * 0.05
			end, 5, if i % 2 == 0 then spark else volt)
			local hem = {}
			for k = 0, 8 do
				hem[k + 1] = skin(i, k / 8, 1)
			end
			Sculpt.tube(wing.glow, hem, flat(0.06), 5, volt)
		end
	end
	return set.pieces
end

-- The long dragons ----------------------------------------------------------------------------------

type Long = { skin: { string }, dark: string, belly: { string }, mane: { string }, horn: { string }, eye: { string } }
local golden: Long = {
	skin = { "FFB01F", "FFC83D", "FFE27A" },
	dark = "C4561A",
	belly = { "FFF6D0", "FFDDA0" },
	mane = { "D9203F", "FF5A3D", "FFB03F" },
	horn = { "B3521A", "F2B05A", "FFF0C4" },
	eye = { "2FD69A", "BFFFE4", "FFFFFF" },
}
local jade: Long = {
	skin = { "12A87C", "2FD69A", "8FF5C8" },
	dark = "0B5C66",
	belly = { "FFFBE0", "FFE9A0" },
	mane = { "FF8A1F", "FFC83D", "FFF08A" },
	horn = { "C9781A", "FFD75E", "FFF6D0" },
	eye = { "FF4D6A", "FFC0C8", "FFFFFF" },
}

-- Head of a long dragon that looks along -Z of `at`. About two studs from nose to neck at `s` 1.
local function regal(set: any, at: CFrame, s: number, look: Long, shaven: boolean?)
	local function p(x: number, y: number, z: number): Vector3
		return at * V(x * s, y * s, z * s)
	end
	Sculpt.ball(set.wet, at * C(0, 0.05 * s, 0.1 * s), V(1.12, 1.0, 1.2) * s, look.skin, 14)
	Sculpt.tube(set.wet, Sculpt.curve({ p(0, 0.12, -0.2), p(0, 0.08, -0.8), p(0, 0.12, -1.34) }, 8), function(t, a)
		return (0.48 - t * 0.12) * s * (1 + 0.08 * cos(a * 2)) * (if t > 0.95 then 0.8 else 1)
	end, 12, { look.skin[2], look.skin[2], look.skin[3] }, 0.62, at:VectorToWorldSpace(V(0, 1, 0)))
	-- Lower jaw, tongue and teeth: always about to laugh.
	Sculpt.tube(set.wet, Sculpt.curve({ p(0, -0.22, 0), p(0, -0.42, -0.6), p(0, -0.38, -1.12) }, 7), function(t)
		return (0.38 - t * 0.1) * s * (if t > 0.95 then 0.8 else 1)
	end, 10, { look.skin[1], look.belly[2] }, 0.42, at:VectorToWorldSpace(V(0, 1, 0)))
	Sculpt.tube(
		set.matte,
		Sculpt.curve({ p(0, -0.24, -0.4), p(0, -0.26, -0.95), p(0, -0.36, -1.42) }, 6),
		flat(0.13 * s),
		7,
		"FF5A7E",
		0.4
	)
	for side = -1, 1, 2 do
		Sculpt.ball(set.wet, at * C(side * 0.2 * s, 0.24 * s, -1.34 * s), V(0.32, 0.28, 0.32) * s, look.skin[3], 9)
		Sculpt.ball(set.matte, at * C(side * 0.21 * s, 0.26 * s, -1.49 * s), V(0.12, 0.1, 0.07) * s, look.dark, 6)
		eye(set, at * C(side * 0.4 * s, 0.42 * s, -0.52 * s) * turn(10, side * -28, 0), 0.4 * s, V2(side * -0.08, 0))
		-- Flaming brow.
		Sculpt.tube(
			set.matte,
			Sculpt.curve({ p(side * 0.16, 0.52, -0.8), p(side * 0.46, 0.76, -0.62), p(side * 0.9, 1.04, -0.2) }, 7),
			function(t)
				return (0.13 * (1 - t) ^ 0.7 + 0.015) * s
			end,
			7,
			look.mane
		)
		for i = 0, 2 do
			cone(
				set.matte,
				at * C(side * (0.14 + i * 0.13) * s, -0.06 * s, (-1.42 + i * i * 0.1) * s) * turn(180, 0, 0),
				(if i == 1 then 0.34 else 0.2) * s,
				0.12 * s,
				"FFFDF0",
				5
			)
		end
		-- Antlers.
		local horn = Sculpt.curve({
			p(side * 0.26, 0.46, 0.05),
			p(side * 0.5, 0.98, 0.4),
			p(side * 0.56, 1.42, 0.95),
			p(side * 0.86, 1.95, 1.15),
		}, 9)
		Sculpt.tube(set.metal, horn, function(t)
			return (0.14 * (1 - t) ^ 0.7 + 0.015) * s
		end, 7, look.horn)
		for _, k in ipairs({ 4, 6 }) do
			Sculpt.tube(
				set.metal,
				{ horn[k], horn[k] + at:VectorToWorldSpace(V(side * 0.34, 0.38, -0.12)) * s },
				taper(0.09 * s),
				6,
				look.horn
			)
		end
		-- Whiskers that float.
		Sculpt.tube(
			set.metal,
			Sculpt.curve({
				p(side * 0.32, 0.14, -1.3),
				p(side * 0.95, 0.02, -1.5),
				p(side * 1.4, 0.4, -1.1),
				p(side * 1.85, 0.12, -0.6),
				p(side * 2.2, 0.5, -0.15),
			}, 16),
			taper(0.065 * s, 0.012 * s),
			6,
			{ look.horn[2], look.horn[3] }
		)
		-- Mane and beard, tuft by tuft.
		for i = 0, 4 do
			local a = rad(-10 + i * 38)
			local root = p(side * sin(a) * 0.44, cos(a) * 0.44, 0.34)
			local tone = look.mane[i % 3 + 1]
			Sculpt.tube(
				set.matte,
				Sculpt.curve({
					root,
					p(side * sin(a) * 0.9, cos(a) * 0.9 + 0.08, 0.8),
					p(side * sin(a) * 1.02, cos(a) * 1.0 + 0.22, 1.5),
				}, 6),
				function(t)
					return (0.25 * (1 - t) ^ 0.7 + 0.015) * s
				end,
				7,
				{ look.mane[1], tone, look.mane[3] }
			)
		end
		-- A beard would hang over the face of the wearer.
		if not shaven then
			Sculpt.tube(
				set.matte,
				Sculpt.curve(
					{ p(side * 0.16, -0.5, -0.85), p(side * 0.24, -0.86, -0.8), p(side * 0.1, -1.2, -0.95) },
					6
				),
				taper(0.13 * s),
				6,
				look.mane
			)
		end
	end
end

-- Body of a long dragon: scales, a pale belly, a flaming back and a tail plume. `path` starts at the tail.
local function serpent(set: any, path: { Vector3 }, wide: number, look: Long, crest: number)
	local function thick(t: number): number
		return wide * (0.16 + 0.84 * sin(math.min(1, t * 1.5) * pi / 2)) * (1 - 0.18 * t ^ 3)
	end
	Sculpt.tube(set.wet, path, thick, 10, scales(look.skin, look.dark, #path - 1, 10))
	for i = 3, #path - 3, crest do
		local way = (path[i + 1] - path[i - 1]).Unit
		-- The back of a loop is its outside.
		local centre = V(0, path[i].Y - 0.5, path[i].Z)
		local out = path[i] - centre
		out = V(path[i].X, 0.55 + path[i].Y * 0.12, path[i].Z * 0.6)
		out = (out - way * out:Dot(way)).Unit
		local t = (i - 1) / (#path - 1)
		local base = path[i] + out * thick(t) * 0.75
		local long = wide * 1.5
		Sculpt.tube(
			set.matte,
			{ base, base + out * long * 0.5 - way * long * 0.1, base + out * long - way * long * 0.6 },
			taper(wide * 0.42),
			6,
			look.mane
		)
	end
	-- Tail plume.
	local back = (path[1] - path[3]).Unit
	local up = if math.abs(back.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)
	for i = -2, 2 do
		local way = (back + up * i * 0.42).Unit
		Sculpt.tube(
			set.matte,
			Sculpt.curve({
				path[2],
				path[1] + way * wide * 1.4,
				path[1] + way * wide * (3.2 - math.abs(i) * 0.4) + up * wide * 0.3,
			}, 6),
			function(t)
				return wide * 0.5 * (1 - t) ^ 0.7 * (0.5 + sin(math.min(1, t * 2) * pi / 2) * 0.5) + 0.01
			end,
			7,
			look.mane
		)
	end
end

-- A little hand with three claws, held out from the body.
local function paw(set: any, from: Vector3, to: Vector3, wide: number, look: Long)
	local bend = from:Lerp(to, 0.5) + V(0, wide * 0.9, 0)
	Sculpt.tube(set.wet, Sculpt.curve({ from, bend, to }, 7), taper(wide * 0.5, wide * 0.45), 8, look.skin)
	local at = aim(to, to - bend)
	for i = -1, 1 do
		cone(set.metal, at * C(i * wide * 0.42, 0, 0) * turn(0, 0, i * -24), wide * 1.2, wide * 0.5, look.horn, 6)
	end
end

-- A small swirl of cloud, the kind long dragons ride on.
local function puff(clay: any, at: CFrame, s: number)
	for _, c in ipairs({
		{ 0, 0, 1 },
		{ 0.62, -0.1, 0.74 },
		{ -0.62, -0.08, 0.78 },
		{ 0.26, 0.36, 0.66 },
		{ -0.28, 0.32, 0.6 },
	}) do
		Sculpt.ball(
			clay,
			at * C(c[1] * s, c[2] * s, 0),
			V(c[3], c[3] * 0.8, c[3] * 0.7) * s,
			{ "FFC8D8", "FFF6F0", "FFFFFF" },
			10
		)
	end
end

local function kingOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- The king's dragon sits on top like a crown.
	local function cap(u: number, v: number): Vector3
		local open = 50 * (1 - math.min(1, v / 0.6) ^ 4)
		local a = rad(open + u * (360 - open * 2))
		local up = sin(v * pi / 2)
		local r = 1.04 * cos(math.max(0, v - 0.3) / 0.7 * pi / 2) ^ 0.6
		return V(sin(a) * r, -0.7 + up * 1.72, -cos(a) * r + 0.1)
	end
	Sculpt.sheet(head.matte, 24, 11, 0.12, cap, scales({ "B3183F", "E03048", "FF5A3D" }, "6B0A24", 11), "6B0A24")
	local rim = {}
	for i = 0, 8 do
		rim[i + 1] = cap(0, i / 8 * 0.58)
	end
	for i = 8, 0, -1 do
		table.insert(rim, cap(1, i / 8 * 0.58))
	end
	Sculpt.tube(head.metal, rim, flat(0.1), 7, { "FFC845", "FFF0B8", "FFC845" })
	regal(head, C(0, 1.34, 0.1), 1.2, golden, true)
	Sculpt.ball(head.glow, C(0, 2.02, -0.42), V(0.42, 0.42, 0.3), { "E0204F", "FFB0C4" }, 12)
	ring(head.metal, C(0, 2.02, -0.42) * turn(90, 0, 0), 0.24, 0.06, "FFE27A", 1, 16)

	-- A robe of red silk with gold clouds.
	local silk = { "FF5A4A", "E02F45", "B3183F" }
	Sculpt.lathe(body.matte, C(), {
		{ 1.05, 0.44 },
		{ 0.95, 0.76, 0.7 },
		{ 0.78, 1.1, 0.64 },
		{ 0.4, 1.16, 0.66 },
		{ 0, 1.08, 0.66 },
		{ -0.4, 1, 0.68 },
		{ -0.8, 1, 0.72 },
	}, 22, silk)
	for side = -1, 1, 2 do
		-- Crossed collar.
		Sculpt.tube(
			body.metal,
			Sculpt.curve({ V(side * 0.62, 1.0, -0.5), V(side * 0.3, 0.42, -0.78), V(side * -0.34, -0.42, -0.74) }, 8),
			flat(0.12),
			6,
			{ "FFC845", "FFF0B8", "FFC845" },
			0.6
		)
		-- Winged shoulders.
		for i = 0, 2 do
			Sculpt.sheet(body.matte, 6, 5, 0.09, function(u, v)
				local z = (u - 0.5) * (1.5 - v * 0.3)
				return V(
					side * (0.72 + v * (1.45 - i * 0.12)),
					0.96 - i * 0.2 + sin(v * pi * 0.6) * 0.42 - v * v * 0.1 - z * z * 0.25,
					z
				)
			end, if i % 2 == 0 then { "E02F45", "FF7A4A" } else { "FFC845", "FFE9A0" }, "8F1238")
		end
		local tip = V(side * 2.12, 1.24, 0)
		Sculpt.ball(body.glow, C(tip), V(0.34, 0.34, 0.34), { "2FD69A", "C4FFE8" }, 9)
		drop(body.matte, C(tip + V(0, -0.55, 0)), 0.8, 0.26, golden.mane)
	end
	-- Jade belt with a golden medallion.
	ring(body.wet, C(0, -0.74, 0), 1.02, 0.15, { "12A87C", "8FF5C8", "12A87C" }, 0.74)
	Sculpt.lathe(
		body.metal,
		C(0, -0.72, -0.8) * turn(-90, 0, 0),
		{ { -0.05, 0.42 }, { 0.06, 0.46 }, { 0.12, 0.36 }, { 0.12, 0.01 } },
		18,
		{ "D98A1F", "FFE9A0", "FFC845" }
	)
	star(body.glow, C(0, -0.72, -0.96), 0.5, "FF5A3D")
	-- Skirt in two layers, with waves along the hem.
	local coat = set.on("torso", nil, nil, nil, -0.7)
	for layer = 0, 1 do
		local function skirt(u: number, v: number): Vector3
			local open = if layer == 0 then 10 else 34
			local a = rad(open + u * (360 - open * 2))
			local r = 0.96 + layer * 0.06 + v ^ 1.2 * (0.86 - layer * 0.12) + sin(u * pi * 15) * 0.07 * v
			return V(sin(a) * r, -0.74 - v * (2.0 - layer * 0.62), -cos(a) * r * (0.74 + v * 0.12))
		end
		Sculpt.sheet(
			coat.matte,
			30,
			6,
			0.07,
			skirt,
			if layer == 0 then { "FFC845", "FFDF8A", "FFF0C4" } else { "D9203F", "E02F45", "8F1238" },
			"8F1238"
		)
		local hem = {}
		for i = 0, 36 do
			hem[i + 1] = skirt(i / 36, 1)
		end
		Sculpt.tube(coat.metal, hem, flat(0.075), 5, if layer == 0 then "FF5A3D" else "FFC845")
		if layer == 1 then
			for i = 0, 5 do
				local at = skirt(0.1 + i * 0.16, 0.66)
				local out = V(at.X, 0.2, at.Z).Unit
				local right = V(0, 1, 0):Cross(out).Unit
				-- A curl of cloud, embroidered.
				local curl = {}
				for k = 0, 14 do
					local b = k / 14 * pi * 3.2
					local r = 0.06 + k * 0.016
					curl[k + 1] = at + out * 0.08 + right * cos(b) * r + V(0, sin(b) * r, 0)
				end
				Sculpt.tube(coat.metal, curl, flat(0.045), 5, "FFE27A")
			end
		end
	end
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, foot = set.on("leg"), set.on("foot")
	limb(arm.matte, silk, 0.02)
	limb(leg.matte, { "FFF0C4", "FFC845" })
	-- Wide sleeves.
	Sculpt.lathe(cuff.matte, C(), {
		{ 0.3, 0.52 },
		{ -0.1, 0.62 },
		{ -0.46, 0.84 },
		{ -0.44, 0.72 },
		{ -0.1, 0.5 },
	}, 16, { "E02F45", "FF5A4A", "FF7A4A", "FFE9A0", "FFE9A0" })
	ring(cuff.metal, C(0, -0.45, 0), 0.8, 0.07, { "FFC845", "FFF0B8", "FFC845" }, 1, 18)
	Sculpt.ball(hand.wet, C(0, 0.05, 0), V(1.06, 1.6, 1.06), golden.skin, 12)
	claws(hand.metal, C(0, -0.4, -0.24) * turn(180, 0, 0), 1.3, 0.3, 0.3, { "FFE9A0", "FFFFFF" })
	Sculpt.ball(foot.matte, C(0, 0.1, -0.2), V(1.24, 1.8, 1.7), { "6B0A24", "E02F45" }, 12)
	Sculpt.ball(foot.metal, C(0, 0.5, -0.94), V(0.5, 1.1, 0.5), { "FFC845", "FFF0B8" }, 9)
	return set.pieces
end

-- The guardian loops behind its king and looks over the shoulder. The pearl floats out of reach.
local function dragonCoil(): { Piece }
	local set = studio()
	local long = set.on("back", "hover", V(0, 0.6, 1), 1)
	local path = Sculpt.curve({
		V(-1.2, -2.5, 1.7),
		V(0.2, -2.3, 1.5),
		V(1.9, -1.5, 1.3),
		V(2.9, 0.2, 1.35),
		V(3.0, 2.2, 1.5),
		V(1.9, 3.9, 1.6),
		V(0, 4.55, 1.55),
		V(-1.8, 4.1, 1.35),
		V(-2.75, 3.0, 0.9),
		V(-2.6, 2.05, 0.1),
	}, 46)
	serpent(long, path, 0.5, jade, 3)
	regal(long, C(-2.6, 2.15, -0.25) * turn(-4, -8, 6), 1.02, jade)
	paw(long, V(2.7, -0.4, 1.3), V(3.7, -0.5, 0.5), 0.36, jade)
	paw(long, V(2.75, 2.8, 1.45), V(3.9, 3.0, 0.8), 0.36, jade)
	paw(long, V(-1.3, 4.3, 1.4), V(-1.5, 5.3, 0.9), 0.36, jade)
	for _, c in ipairs({
		{ 3.3, -1.9, 1.7, 1.15 },
		{ -2.2, -2.2, 1.9, 1.05 },
		{ 1.5, 4.7, 2.1, 0.9 },
		{ -3.7, 3.7, 1.7, 0.85 },
	}) do
		puff(long.matte, C(c[1], c[2], c[3]), c[4])
	end
	local pearl = set.on("back", "hover", V(2.75, 1.2, 0.2), -1)
	Sculpt.ball(pearl.glow, C(2.75, 1.4, 0), V(0.86, 0.86, 0.86), { "FF8A1F", "FFD75E", "FFF6C4" }, 14)
	for i = 0, 4 do
		local a = rad(i * 72)
		local root = V(2.75 + sin(a) * 0.36, 1.4 + cos(a) * 0.36, 0.1)
		Sculpt.tube(
			pearl.glow,
			Sculpt.curve({
				root,
				root + V(sin(a + 0.4) * 0.4, cos(a + 0.4) * 0.4, 0.14),
				root + V(sin(a + 0.9) * 0.68, cos(a + 0.9) * 0.68, 0.24),
			}, 5),
			taper(0.17),
			6,
			{ "FF5A3D", "FF9A1F", "FFE27A" }
		)
	end
	return set.pieces
end

-- A baby on the back that wants to see everything.
local function babyDragon(): { Piece }
	local set = studio()
	local still = set.on("back")
	local skin = { "1FA878", "2FC98A", "6FE8B0" }
	local peach = { "F5CF8A", "FFE6B4" }
	Sculpt.ball(still.wet, C(0.1, 0.35, 0.78), V(1.6, 1.75, 1.3), skin, 16)
	Sculpt.ball(still.wet, C(0.1, 0.25, 1.05), V(1.1, 1.3, 0.95), { "2FC98A", "7CF5C0" }, 12)
	-- Head leans over the shoulder.
	local at = C(0.95, 1.95, 0.1) * turn(4, -10, -12)
	Sculpt.ball(still.wet, at, V(1.75, 1.55, 1.6), skin, 18)
	Sculpt.ball(still.wet, at * C(0, -0.22, -0.66), V(1.15, 0.74, 0.8), peach, 14)
	for side = -1, 1, 2 do
		eye(still, at * C(side * 0.43, 0.24, -0.66) * turn(6, side * -22, 0), 0.54, V2(side * -0.05, 0.02))
		Sculpt.ball(still.matte, at * C(side * 0.17, 0, -1.04), V(0.1, 0.08, 0.06), "0F6B58", 6)
		Sculpt.ball(
			still.matte,
			at * C(side * 0.66, -0.12, -0.7) * turn(0, side * -40, 0),
			V(0.3, 0.2, 0.08),
			"FF8FA8",
			8
		)
		cone(
			still.metal,
			at * C(side * 0.44, 0.62, 0.05) * turn(-14, 0, side * -22),
			0.72,
			0.36,
			{ "FFB01F", "FFF6C4" },
			9
		)
		Sculpt.sheet(still.matte, 5, 4, 0.08, function(u, v)
			local low = V(side * 0.78, 0.26 - u * 0.5, 0.1)
			return at * low:Lerp(V(side * (1.62 - u * 0.3), 0.72 - u * 0.75, 0.42), v * (1 - sin(u * pi) * 0.2))
		end, { "2FC98A", "FFB01F", "FFE27A" })
		-- Little hands on the shoulders.
		Sculpt.tube(
			still.wet,
			Sculpt.curve({ V(side * 0.62, 0.55, 0.5), V(side * 1.02, 1.0, 0.1), V(side * 0.94, 1.0, -0.52) }, 7),
			flat(0.25),
			9,
			skin
		)
		for i = -1, 1 do
			cone(still.matte, C(side * 0.94 + i * 0.15, 0.94, -0.7) * turn(-100, 0, 0), 0.24, 0.14, "FFF6D0", 5)
		end
		Sculpt.ball(still.wet, C(side * 0.74 + 0.05, -0.5, 0.35) * turn(20, 0, side * 18), V(0.62, 0.9, 0.66), skin, 11)
		-- Wings a size too small.
		local wing = set.on("back", "flap", V(side * 0.4, 0.7, 1.3), side)
		local root = V(side * 0.4 + 0.1, 0.7, 1.3)
		local ends = { V(side * 2.0, 1.9, 1.75), V(side * 2.35, 1.0, 1.85), V(side * 1.9, 0.2, 1.75) }
		for i = 1, 2 do
			Sculpt.sheet(wing.matte, 5, 5, 0.06, function(u, v)
				return root:Lerp(ends[i]:Lerp(ends[i + 1], u), v * (1 - sin(u * pi) * 0.22))
			end, { "FF9A1F", "FFC83D", "FFF08A" })
		end
		for i = 1, 3 do
			Sculpt.tube(wing.wet, { root, ends[i], ends[i] + (ends[i] - root).Unit * 0.12 }, taper(0.12, 0.04), 7, skin)
		end
	end
	-- Smile with one tooth, and a crest that has just started to grow.
	local smile = {}
	for i = 0, 8 do
		local x = (i / 8 - 0.5) * 2
		smile[i + 1] = at * V(x * 0.34, -0.34 + x * x * 0.14, -1.02 + x * x * 0.1)
	end
	Sculpt.tube(still.matte, smile, flat(0.035), 5, "0F6B58")
	cone(still.matte, at * C(0.13, -0.32, -1.03) * turn(180, 0, 0), 0.18, 0.14, "FFFFFF", 5)
	for i = 0, 3 do
		local a = rad(-16 + i * 30)
		cone(
			still.matte,
			at * C(0, cos(a) * 0.72, sin(a) * 0.74) * turn(math.deg(a), 0, 0),
			0.5 - i * 0.04,
			0.32,
			{ "FF8A1F", "FFE27A" },
			6
		)
	end
	-- Half of the shell is still a hat.
	Sculpt.lathe(
		still.matte,
		at * C(-0.08, 0.62, 0.02) * turn(-8, 0, 10),
		{ { -0.06, 0.6 }, { 0.1, 0.62 }, { 0.32, 0.5 }, { 0.5, 0.26 }, { 0.56, 0.01 } },
		18,
		{ "FFFFFF", "FFF3DC", "FFFFFF" },
		function(t, a)
			return 1, if t < 0.1 then (if math.floor(a / (pi * 2) * 18 + 0.5) % 2 == 0 then -0.13 else 0.06) else 0
		end
	)
	for i = 0, 3 do
		local a = i * 1.7
		Sculpt.ball(
			still.matte,
			at * C(-0.08, 0.62, 0.02) * turn(-8, 0, 10) * C(sin(a) * 0.5, 0.26, -cos(a) * 0.5),
			V(0.2, 0.2, 0.2),
			({ "FF7AA8", "5FB4FF", "FFC83D", "B07CFF" })[i + 1],
			7
		)
	end
	local tip = set.on("back", "wag", V(0.1, -0.3, 1.2), 1)
	local path = Sculpt.curve({ V(0.1, -0.3, 1.2), V(-0.1, -0.9, 1.9), V(-0.6, -1.1, 2.5), V(-1.2, -0.7, 2.75) }, 12)
	Sculpt.tube(tip.wet, path, function(t)
		return 0.42 * (1 - t) ^ 0.7 + 0.08
	end, 10, skin)
	Sculpt.ball(
		tip.glow,
		aim(path[13], path[13] - path[11]) * C(0, 0.3, 0),
		V(0.42, 0.8, 0.42),
		{ "FF6A2B", "FFC21F", "FFF27A" },
		9
	)
	return set.pieces
end

-- Auras ---------------------------------------------------------------------------------------------

-- A golden dragon flies circles from the ground to the waist.
local function dragonRing(): { Piece }
	local set = studio()
	local ride = set.on("floor", "orbit", V(0, 0, 0), 0.9)
	local path = {}
	for i = 0, 50 do
		local t = i / 50
		local a = rad(-190 + t * 400)
		local r = 2.5 + t * 0.75 + sin(t * 11) * 0.14
		path[i + 1] = V(-sin(a) * r, -2.75 + t * 2.7 + sin(t * 13) * 0.16, -cos(a) * r)
	end
	serpent(ride, path, 0.42, golden, 3)
	local last = path[51]
	local way = (path[51] - path[49]).Unit
	local flatWay = V(way.X, way.Y * 0.4, way.Z).Unit
	local right = flatWay:Cross(V(0, 1, 0)).Unit
	regal(ride, CFrame.fromMatrix(last + flatWay * 0.3, right, right:Cross(flatWay), -flatWay), 0.86, golden)
	for _, k in ipairs({ 16, 30, 41 }) do
		local out = V(path[k].X, 0, path[k].Z).Unit
		paw(ride, path[k], path[k] + out * 0.8 + V(0, -0.3, 0), 0.32, golden)
	end
	-- It chases a pearl of fire that it will never catch.
	local a = rad(210 + 78)
	local spot = V(-sin(a) * 3.3, 0.1, -cos(a) * 3.3)
	Sculpt.ball(ride.glow, C(spot), V(0.62, 0.62, 0.62), { "FF5A3D", "FFB01F", "FFF27A" }, 12)
	local sky = set.on("floor", "orbit", V(0, 0, 0), -0.3)
	for i = 0, 5 do
		local b = i / 6 * pi * 2
		puff(sky.matte, C(sin(b) * 3.2, -2.85, -cos(b) * 3.2) * turn(0, -math.deg(b), 0), 0.95 + i % 2 * 0.25)
	end
	return set.pieces
end

-- Three nests of trouble: eggs that are about to hatch.
local function eggAura(): { Piece }
	local set = studio()
	local line = set.on("floor", "orbit", V(0, 0, 0), 0.6)
	local kinds = {
		{ "FF4D5E", "FF9A6A", "FFD0A0" },
		{ "2F9CFF", "7CD0FF", "D6F4FF" },
		{ "FFB01F", "FFE04A", "FFF6B0" },
		{ "2FC98A", "7CF5C0", "D6FFEC" },
		{ "8A5CFF", "C09CFF", "ECDCFF" },
	}
	for i, tones in ipairs(kinds) do
		local open = i % 2 == 1
		local at = turn(0, i * 72, 0) * C(0, -3.1, -3) * turn(0, if open then 90 else 180, if open then 0 else 8)
		local function shell(low: number, high: number, jag: number)
			local profile = {}
			for k = 0, 8 do
				local t = low + (high - low) * k / 8
				profile[k + 1] = { t * 1.62, math.max(0.01, sin(math.clamp(t, 0, 1) ^ 0.82 * pi) ^ 0.62 * 0.62) }
			end
			Sculpt.lathe(line.wet, at, profile, 18, function(t, a)
				local dot = sin(a * pi * 8 + i) * sin(t * 9 + i * 2)
				return Color3.fromHex(tones[2]):Lerp(
					Color3.fromHex(if dot > 0.35 then tones[1] else tones[3]),
					if dot > 0.35 then 0.9 else 0.35
				)
			end, function(t, a)
				local edge = if jag > 0 and t > 0.99
					then (if math.floor(a / (pi * 2) * 18 + 0.5) % 2 == 0 then 0.14 else -0.1)
					else 0
				return 1, edge
			end)
		end
		if open then
			shell(0.02, 0.56, 1)
			-- The baby inside.
			local face = at * C(0, 1.18, 0)
			Sculpt.ball(line.wet, face, V(0.98, 0.92, 0.94), { tones[1], tones[2] }, 13)
			Sculpt.ball(line.wet, face * C(0, -0.1, -0.4), V(0.6, 0.4, 0.46), { "FFE9C4", "FFFBEA" }, 10)
			for side = -1, 1, 2 do
				eye(line, face * C(side * 0.23, 0.12, -0.38) * turn(4, side * -20, 0), 0.3)
				cone(
					line.metal,
					face * C(side * 0.25, 0.38, 0) * turn(0, 0, side * -24),
					0.42,
					0.2,
					{ "FFC21F", "FFF6C4" },
					7
				)
				Sculpt.ball(line.wet, at * C(side * 0.4, 0.92, -0.4), V(0.26, 0.22, 0.28), { tones[1], tones[2] }, 7)
			end
			-- A piece of shell for a hat.
			Sculpt.lathe(
				line.wet,
				face * C(0, 0.36, 0) * turn(-6, 0, 14),
				{ { 0, 0.36 }, { 0.16, 0.3 }, { 0.28, 0.14 }, { 0.31, 0.01 } },
				12,
				{ tones[3], tones[2] }
			)
			drop(line.glow, face * C(0, -0.02, -0.92) * turn(-90, 0, 0), 0.6, 0.3, { "FFF27A", "FFB01F", "FF5A2B" })
		else
			shell(0.02, 0.99, 0)
			-- Cracks, and two eyes in the dark.
			local crack = {}
			for k = 0, 8 do
				local a = rad(-70 + k * 17.5)
				crack[k + 1] = at * V(sin(a) * 0.645, 0.92 + (if k % 2 == 0 then 0.1 else -0.1), -cos(a) * 0.645)
			end
			Sculpt.tube(line.glow, crack, flat(0.045), 5, "FFE93F")
			for side = -1, 1, 2 do
				Sculpt.ball(line.matte, at * C(side * 0.2, 0.62, -0.58), V(0.24, 0.26, 0.12), "1A1030", 8)
				Sculpt.ball(line.glow, at * C(side * 0.2, 0.64, -0.64), V(0.12, 0.14, 0.06), "FFF27A", 7)
			end
		end
		-- Straw and a few gold coins.
		for k = 0, 8 do
			local a = k / 9 * pi * 2
			Sculpt.tube(line.matte, {
				at * V(sin(a) * 0.4, 0.06, cos(a) * 0.4),
				at * V(sin(a + 0.7) * 0.86, 0.1 + k % 2 * 0.12, cos(a + 0.7) * 0.86),
			}, taper(0.1, 0.04), 5, { "C9822A", "F6CF6A" })
		end
	end
	return set.pieces
end

-- A storm that never touches its owner.
local function stormAura(): { Piece }
	local set = studio()
	local belt = set.on("floor", "orbit", V(0, 0, 0), 1.5)
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		local out = V(sin(a), 0, -cos(a))
		local side = V(cos(a), 0, sin(a))
		local r = 2.5 + i % 2 * 0.4
		local path = {}
		for k = 0, 6 do
			local t = k / 6
			path[k + 1] = out * (r + sin(k * 2.3 + i) * 0.16)
				+ side * ((if k % 2 == 0 then 0.32 else -0.32) + t * 0.5)
				+ V(0, -3 + t * (3.9 - i % 3 * 0.5), 0)
		end
		Sculpt.tube(belt.glow, path, function(t)
			return 0.13 * (0.35 + sin(t * pi) * 0.75) + 0.01
		end, 6, if i % 2 == 0 then spark else volt)
		-- Forks.
		Sculpt.tube(belt.glow, {
			path[4],
			path[4] + side * 0.6 + V(0, 0.3, 0),
			path[4] + side * 0.55 + V(0, 0.55, 0),
			path[4] + side * 1.05 + V(0, 0.95, 0),
		}, taper(0.09), 5, if i % 2 == 0 then spark else volt)
	end
	-- Rings of charge on the ground, and thunderclouds rolling over them.
	local ground = set.on("floor", "orbit", V(0, 0, 0), -0.5)
	for loop = 0, 1 do
		local path = {}
		for i = 0, 48 do
			local a = i / 48 * pi * 2
			local r = 2.1 + loop * 1.1 + (if i % 2 == 0 and i < 48 then 0.2 else -0.1)
			path[i + 1] = V(sin(a) * r, -3.04, -cos(a) * r)
		end
		path[49] = path[1]
		Sculpt.tube(ground.glow, path, flat(0.05), 5, if loop == 0 then "3FE0FF" else "FFC21F")
	end
	for i = 0, 8 do
		local a = i / 9 * pi * 2
		local at = C(sin(a) * 3.25, -2.78, -cos(a) * 3.25)
		for k = -1, 1 do
			Sculpt.ball(
				ground.matte,
				at * C(k * 0.4, k * k * -0.08, k * 0.2),
				V(0.92, 0.68, 0.8) * (1 - math.abs(k) * 0.2),
				{ "1E1448", "4A34A0", "9A7CF0" },
				9
			)
		end
	end
	return set.pieces
end

-- Particles and ribbons -----------------------------------------------------------------------------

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

Dragons.sparks = {
	frostDragon = {
		spray(
			"torso",
			V(0, 0.5, 0),
			V(4, 4, 4),
			"glint",
			{ "FFFFFF", "9CE8FF" },
			{ rate = 10, size = 0.5, rise = -1.2 }
		),
		spray(
			"head",
			V(0, 0.95, -1.9),
			V(0.5, 0.1, 0.2),
			"soft",
			{ "FFFFFF", "BDEBFF" },
			{ rate = 8, size = 0.7, speed = 1.6 }
		),
	},
	stormDragon = {
		spray(
			"torso",
			V(0, 0, 0),
			V(3.6, 4, 3.4),
			"glint",
			{ "FFF27A", "4FF0FF" },
			{ rate = 14, size = 0.7, life = 0.4, speed = 1 }
		),
	},
	kingDragon = {
		spray(
			"torso",
			V(0, -0.6, 0),
			V(4, 4, 4),
			"glint",
			{ "FFF6C4", "FFC83D" },
			{ rate = 12, size = 0.6, rise = 0.8 }
		),
	},
	frostWings = {
		spray(
			"back",
			V(3, 1.4, 1),
			V(5, 5, 0.8),
			"shard",
			{ "FFFFFF", "9CD8FF" },
			{ rate = 7, size = 0.4, life = 1.8, rise = -1.6 }
		),
		spray(
			"back",
			V(-3, 1.4, 1),
			V(5, 5, 0.8),
			"shard",
			{ "FFFFFF", "E0B8FF" },
			{ rate = 7, size = 0.4, life = 1.8, rise = -1.6 }
		),
	},
	stormWings = {
		spray(
			"back",
			V(3.4, 1.8, 1.2),
			V(5.4, 5, 0.8),
			"glint",
			{ "FFF27A", "FFC21F" },
			{ rate = 9, size = 0.9, life = 0.35 }
		),
		spray(
			"back",
			V(-3.4, 1.8, 1.2),
			V(5.4, 5, 0.8),
			"glint",
			{ "9CF4FF", "3FE0FF" },
			{ rate = 9, size = 0.9, life = 0.35 }
		),
	},
	dragonCoil = {
		spray(
			"back",
			V(0, 1.2, 1.2),
			V(7, 7, 0.8),
			"glint",
			{ "FFF6C4", "8FF5C8" },
			{ rate = 12, size = 0.7, life = 0.9 }
		),
		spray(
			"back",
			V(2.75, 1.4, 0),
			V(0.6, 0.6, 0.4),
			"flame",
			{ "FFE27A", "FF5A3D" },
			{ rate = 8, size = 0.6, life = 0.8, rise = 2 }
		),
	},
	babyDragon = {
		spray(
			"back",
			V(-1.2, -0.4, 2.75),
			V(0.3, 0.3, 0.3),
			"flame",
			{ "FFF27A", "FF6A2B" },
			{ rate = 7, size = 0.45, life = 0.6, rise = 2 }
		),
	},
	dragonRing = {
		spray(
			"floor",
			V(0, -2, 0),
			V(6.4, 1.6, 6.4),
			"glint",
			{ "FFF6C4", "FFC83D" },
			{ rate = 14, size = 0.6, rise = 1.2 }
		),
	},
	eggAura = {
		spray(
			"floor",
			V(0, -2.2, 0),
			V(6.2, 1.2, 6.2),
			"star",
			{ "FFE27A", "FF8FC4" },
			{ rate = 8, size = 0.36, rise = 1.4 }
		),
	},
	stormAura = {
		spray(
			"floor",
			V(0, -1.4, 0),
			V(6, 3.4, 6),
			"glint",
			{ "FFF27A", "4FF0FF" },
			{ rate = 16, size = 0.9, life = 0.35 }
		),
	},
} :: { [string]: { Kit.Spark } }

local function trails(x: number, y: number, z: number, first: string, last: string): { Kit.Ribbon }
	local list: { Kit.Ribbon } = {}
	for side = -1, 1, 2 do
		table.insert(list, {
			motion = "flap",
			side = side,
			a = V(side * x, y, z),
			b = V(side * (x - 0.3), y - 0.5, z),
			tones = { first, last },
			life = 0.6,
		})
	end
	return list
end

Dragons.ribbons = {
	frostWings = trails(5.6, 5.3, 1.3, "FFFFFF", "7CC8FF"),
	stormWings = trails(7.2, 3.7, 1.7, "FFF27A", "8A4CF0"),
} :: { [string]: { Kit.Ribbon } }

Dragons.build = {
	frostDragon = frostOutfit,
	stormDragon = stormOutfit,
	kingDragon = kingOutfit,
	frostWings = frostWings,
	stormWings = stormWings,
	dragonCoil = dragonCoil,
	babyDragon = babyDragon,
	dragonRing = dragonRing,
	eggAura = eggAura,
	stormAura = stormAura,
} :: { [string]: () -> { Piece } }

return Dragons
