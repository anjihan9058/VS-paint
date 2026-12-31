--!strict
-- A hungry shark, a cardboard robot, a crayon rocket and the coat of the operators. Rules as in Showpieces.
local Sculpt = require(if script then script.Parent.Sculpt else "./Sculpt")
local Kit = require(if script then script.Parent.ShowKit else "./ShowKit")
local Kid = {}
local V, C, V2 = Vector3.new, CFrame.new, Vector2.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi

type Piece = Kit.Piece

local turn, aim, studio, ring, cone = Kit.turn, Kit.aim, Kit.studio, Kit.ring, Kit.cone
local limb, star, flat, taper, eye, plump = Kit.limb, Kit.star, Kit.flat, Kit.taper, Kit.eye, Kit.plump
local ink = "2B2140"

-- A box with sharp edges. The top is lighter than the sides, and the bottom is darker.
local function box(clay: any, at: CFrame, size: Vector3, tone: string, light: string?)
	local base, bright = Color3.fromHex(tone), Color3.fromHex(light or tone)
	local half = size / 2
	local axes = { V(1, 0, 0), V(0, 1, 0), V(0, 0, 1) }
	for i, n in ipairs(axes) do
		local a, b = axes[i % 3 + 1], axes[(i + 1) % 3 + 1]
		for side = -1, 1, 2 do
			local spots = {}
			for k, p in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
				local spot = (n * side + a * p[1] + b * p[2]) * half
				table.insert(clay.verts, at * spot)
				table.insert(clay.tones, base:Lerp(bright, 0.5 + spot.Y / size.Y))
				spots[k] = #clay.verts
			end
			local order = if side == 1 then { 1, 2, 3, 1, 3, 4 } else { 1, 3, 2, 1, 4, 3 }
			for _, k in ipairs(order) do
				table.insert(clay.tris, spots[k])
			end
		end
	end
end

-- A crayon line on the front of `at`, with the wobble of a small hand.
local function scribble(clay: any, at: CFrame, points: { Vector2 }, wide: number, tone: string)
	local path = {}
	for i, p in ipairs(points) do
		path[i] = at * V(p.X + sin(i * 1.3) * wide * 0.22, p.Y + cos(i * 1.9) * wide * 0.22, 0)
	end
	Sculpt.tube(clay, path, function(t)
		return wide * (0.46 + sin(t * 23) * 0.06)
	end, 5, tone)
end

local function loop(x: number, y: number, wide: number, tall: number, count: number): { Vector2 }
	local points = {}
	for i = 0, count + 1 do
		local a = i / count * pi * 2
		points[i + 1] = V2(x + cos(a) * wide, y + sin(a) * tall)
	end
	return points
end

-- Eaten by a shark, and quite calm about it.
local function sharkOutfit(): { Piece }
	local set = studio()
	local head = set.on("head")
	local top, side_, belly = Color3.fromHex("1C62C8"), Color3.fromHex("3FA0F5"), Color3.fromHex("DCEBFA")
	local function shell(u: number, v: number): Vector3
		local open = 54 * (1 - v ^ 5)
		local a = rad(open + u * (360 - open * 2))
		local up = sin(v * pi / 2)
		local r = 1.24 * cos(math.max(0, v - 0.3) / 0.7 * pi / 2) ^ 0.55
		return V(sin(a) * r, -1.05 + up * 2.5, -cos(a) * r + 0.22)
	end
	Sculpt.sheet(head.wet, 26, 13, 0.14, shell, "F0507E", function(v, u)
		local front = math.abs(u - 0.5) * 2
		local tone = side_:Lerp(top, math.clamp(v * 1.3, 0, 1))
		return tone:Lerp(belly, math.clamp((front - 0.62) * 3, 0, 1) * math.clamp(1.6 - v * 2.4, 0, 1))
	end)
	-- The snout reaches far over the face.
	Sculpt.tube(
		head.wet,
		Sculpt.curve({ V(0, 0.98, 0.5), V(0, 1.22, -0.5), V(0, 1.3, -1.35), V(0, 1.22, -2.05) }, 12),
		function(t, a)
			return 1.12 * (1 - t ^ 2.2) ^ 0.62 + 0.03
		end,
		18,
		function(t, a)
			local up = 0.5 + 0.5 * sin(a * pi * 2)
			return side_:Lerp(top, up * 0.9)
		end,
		0.52
	)
	Sculpt.sheet(head.wet, 14, 5, 0.08, function(u, v)
		local x = (u - 0.5) * 2
		return V(x * 0.98 * (1 - v ^ 2.4) ^ 0.5, 0.78 + v * 0.18 + x * x * 0.05, -0.62 - v * 1.3)
	end, { "FF7FA0", "FFD6E0", "F6FBFF" })
	-- Gums and teeth all the way round.
	local gum = {}
	for i = 0, 28 do
		local a = i / 28 * pi * 2
		gum[i + 1] = V(sin(a) * 1.0, 0.0 + cos(a) * 0.92, -0.76 - math.max(0, cos(a)) * 0.34)
	end
	gum[29] = gum[1]
	Sculpt.tube(head.wet, gum, flat(0.15), 8, { "FF6A90", "FF9AB4", "FF6A90" })
	for row = 0, 1 do
		for i = 0, 15 do
			local a = (i + row * 0.5) / 16 * pi * 2
			local up = cos(a)
			local spot =
				V(sin(a) * (0.97 + row * 0.1), up * (0.89 + row * 0.1), -0.86 - math.max(0, up) * 0.36 + row * 0.12)
			local long = if row == 1 then 0.2 elseif math.abs(up) > 0.6 then 0.36 else 0.26
			Sculpt.gem(head.matte, aim(spot, V(-sin(a), -up, -0.4)), long, 0.25, 0.14, 0.14, 4, "F2ECE0", "FFFFFF")
		end
	end
	for side = -1, 1, 2 do
		eye(head, C(side * 0.98, 1.36, -0.72) * turn(4, side * -52, 0), 0.6, V2(side * -0.12, -0.02))
		-- A brow that means business.
		Sculpt.tube(
			head.matte,
			Sculpt.curve({ V(side * 0.7, 1.56, -1.12), V(side * 1.02, 1.76, -0.88), V(side * 1.24, 1.82, -0.42) }, 7),
			function(t)
				return 0.05 + sin(t * pi) * 0.07
			end,
			7,
			"123F8F"
		)
		Sculpt.ball(head.matte, C(side * 0.26, 1.38, -2.0), V(0.12, 0.09, 0.1), "123F8F", 7)
		-- Gills.
		for i = 0, 2 do
			Sculpt.tube(
				head.matte,
				Sculpt.curve({
					V(side * 1.24, 0.72 - i * 0.03, 0.12 + i * 0.26),
					V(side * 1.29, 0.36, 0.2 + i * 0.26),
					V(side * 1.24, 0.02 + i * 0.03, 0.12 + i * 0.26),
				}, 6),
				flat(0.05),
				6,
				"123F8F"
			)
		end
	end
	-- Dorsal fin with a bite taken out of it, by a bigger one.
	plump(head.wet, C(0, 1.3, 0.55) * turn(0, 90, 0), {
		V2(0.75, -0.1),
		V2(0.5, 0.55),
		V2(0.05, 1.25),
		V2(-0.6, 1.75),
		V2(-0.72, 1.7),
		V2(-0.56, 1.3),
		V2(-0.62, 1.08),
		V2(-0.42, 0.98),
		V2(-0.5, 0.76),
		V2(-0.36, 0.64),
		V2(-0.5, 0.3),
		V2(-0.62, -0.1),
	}, 0.34, "1C62C8", "3FA0F5")
	-- A little fish that thinks it is safe up there.
	local fish = C(0.52, 2.2, -0.62) * turn(0, 20, 10)
	Sculpt.ball(head.wet, fish, V(0.34, 0.46, 0.66), { "FF8A1F", "FFC83D" }, 11)
	Sculpt.ball(head.matte, fish * C(0, 0, 0.02), V(0.36, 0.48, 0.12), "FFFFFF", 9)
	plump(
		head.matte,
		fish * C(0, 0, 0.42) * turn(0, 90, 0),
		{ V2(0.12, 0), V2(-0.22, 0.26), V2(-0.12, 0), V2(-0.22, -0.26) },
		0.1,
		"FF8A1F",
		"FFC83D"
	)
	for side = -1, 1, 2 do
		eye(head, fish * C(side * 0.13, 0.08, -0.2) * turn(0, side * -40, 0), 0.17)
	end

	local body = set.on("torso")
	Sculpt.lathe(
		body.wet,
		C(),
		{
			{ 1.1, 0.9, 0.86 },
			{ 0.8, 1.2, 0.84 },
			{ 0.35, 1.34, 0.86 },
			{ -0.15, 1.36, 0.88 },
			{ -0.65, 1.3, 0.86 },
			{ -1.05, 1.2, 0.84 },
			{ -1.3, 1.02, 0.84 },
		},
		28,
		function(_, a)
			local front = cos(a * pi * 2)
			local wave = side_:Lerp(top, math.clamp(-front * 1.2, 0, 1))
			return wave:Lerp(belly, math.clamp((front - 0.42) * 5, 0, 1))
		end
	)
	-- What it had before lunch: a sign with the menu of today.
	local plate = C(0, -0.12, -1.24)
	Sculpt.lathe(
		body.matte,
		plate * turn(-90, 0, 0),
		{ { -0.04, 0.5 }, { 0.04, 0.62 }, { 0.07, 0.6 }, { 0.02, 0.42 }, { 0.02, 0.01 } },
		22,
		{ "C21F3A", "E02F45", "E02F45", "FFE9A0", "FFE9A0" }
	)
	-- Fork, knife and a stick figure in between.
	for side = -1, 1, 2 do
		Sculpt.tube(
			body.metal,
			{ plate * V(side * 0.82, -0.42, 0.04), plate * V(side * 0.82, 0.1, -0.02) },
			flat(0.055),
			7,
			"DDE6F5"
		)
	end
	for i = -1, 1 do
		Sculpt.tube(
			body.metal,
			{ plate * V(-0.82 + i * 0.1, 0.12, -0.02), plate * V(-0.82 + i * 0.1, 0.42, -0.02) },
			flat(0.035),
			6,
			"DDE6F5"
		)
	end
	Sculpt.tube(body.metal, { plate * V(-0.94, 0.12, -0.02), plate * V(-0.7, 0.12, -0.02) }, flat(0.045), 6, "DDE6F5")
	plump(
		body.metal,
		plate * C(0.82, 0.28, -0.02),
		{ V2(-0.06, -0.2), V2(0.1, -0.2), V2(0.1, 0.16), V2(0, 0.28), V2(-0.06, 0.16) },
		0.06,
		"B8C6E0",
		"F4F8FF"
	)
	local man = plate * C(0, 0, -0.09)
	scribble(body.matte, man, loop(0, 0.2, 0.12, 0.12, 12), 0.07, ink)
	scribble(body.matte, man, { V2(0, 0.08), V2(0, -0.18), V2(-0.12, -0.36) }, 0.07, ink)
	scribble(body.matte, man, { V2(0, -0.18), V2(0.12, -0.36) }, 0.07, ink)
	scribble(body.matte, man, { V2(-0.2, 0.12), V2(0, -0.02), V2(0.2, 0.12) }, 0.07, ink)
	-- Side fins as shoulder pads.
	for side = -1, 1, 2 do
		plump(body.wet, C(side * 1.2, 0.68, 0.1) * turn(0, side * 24, side * -14), {
			V2(-side * 0.35, 0.3),
			V2(side * 0.5, 0.32),
			V2(side * 1.2, -0.1),
			V2(side * 1.5, -0.62),
			V2(side * 1.0, -0.5),
			V2(side * 0.5, -0.42),
			V2(-side * 0.3, -0.3),
		}, 0.36, "1C62C8", "5AB8FF")
	end
	-- Tail.
	local wag = set.on("torso", "wag", V(0, -0.7, 0.8), 1)
	Sculpt.tube(
		wag.wet,
		Sculpt.curve({ V(0, -0.5, 0.6), V(0, -0.95, 1.4), V(0, -0.9, 2.3), V(0, -0.45, 3.0) }, 12),
		function(t)
			return 0.86 * (1 - t) ^ 0.8 + 0.17
		end,
		14,
		{ "2F86E8", "1C62C8" }
	)
	plump(wag.wet, C(0, -0.3, 3.1) * turn(0, 90, 0), {
		V2(0.32, 0),
		V2(0.05, 0.55),
		V2(-0.42, 1.35),
		V2(-0.95, 1.85),
		V2(-0.74, 1.0),
		V2(-0.42, 0.1),
		V2(-0.62, -0.5),
		V2(-0.84, -1.05),
		V2(-0.3, -0.72),
		V2(0.1, -0.34),
	}, 0.36, "1C62C8", "5AB8FF")
	-- The swimmer's own arms and legs stick out: striped sleeves, trunks and flippers.
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.wet, { "3FA0F5", "2F86E8" }, 0.03)
	ring(cuff.matte, C(0, -0.32, 0), 0.52, 0.12, { "FFFFFF", "FFFFFF" }, 1, 16)
	Sculpt.ball(hand.wet, C(0, 0.05, 0), V(1.14, 1.7, 1.14), { "2F86E8", "5AB8FF" }, 12)
	limb(leg.matte, { "FFD02E", "FF9A1F" }, 0.1, 0.56)
	for i = 0, 2 do
		ring(shin.matte, C(0, 0.3 - i * 0.26, 0), 0.52, 0.08, if i % 2 == 0 then "FFFFFF" else "FF4D6A", 1, 16)
	end
	Sculpt.sheet(foot.matte, 8, 7, 0.24, function(u, v)
		local x = (u - 0.5) * (0.9 + v * 1.1)
		return V(x, 0.12 - v * 0.34 + cos(u * pi * 6) * 0.05 * v, 0.5 - v * 2.2 + math.abs(u - 0.5) * v * 0.5)
	end, { "12A87C", "2FC98A", "5FEBA8" })
	Sculpt.ball(foot.matte, C(0, 0.3, 0), V(1.16, 1.5, 1.2), { "2FC98A", "7CF5C0" }, 11)
	return set.pieces
end

local kraft, pale, shade = "D9A05E", "F2C78A", "A86F34"

-- The best robot in the world, made on a Sunday.
local function boxRobot(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	-- Head: five panels around a window.
	local wide, tall, deep = 2.35, 2.2, 1.95
	box(head.matte, C(0, 0.32, deep / 2 - 0.02), V(wide, tall, 0.1), kraft, pale)
	for side = -1, 1, 2 do
		box(head.matte, C(side * wide / 2, 0.32, 0), V(0.1, tall, deep), kraft, pale)
		box(head.matte, C(side * 0.92, -0.03, -deep / 2), V(0.52, 1.5, 0.1), kraft, pale)
	end
	box(head.matte, C(0, 1.06, -deep / 2), V(wide + 0.02, 0.78, 0.1), kraft, pale)
	box(head.matte, C(0, 0.98, 0), V(wide - 0.1, 0.08, deep - 0.1), shade, kraft)
	-- Open flaps.
	for _, f in ipairs({ { 0, 1, wide, 0.62 }, { 180, 1, wide, 0.7 }, { 90, 1.2, deep, 0.8 }, { -90, 1.2, deep, 0.8 } }) do
		local at = turn(0, f[1], 0)
			* C(0, 1.4, -(if f[2] == 1 then deep else wide) / 2)
			* turn(-52 + f[1] % 7 * 4, 0, 0)
		box(head.matte, at * C(0, f[4] / 2, 0), V(f[3] - 0.08, f[4], 0.09), kraft, "FFDDA8")
	end
	-- Crayon face on the forehead: one eye is bigger, as it should be.
	local front = C(0, 1.06, -deep / 2 - 0.07)
	for i, e in ipairs({ { -0.5, 0.33 }, { 0.5, 0.25 } }) do
		Sculpt.lathe(
			head.matte,
			front * C(e[1], 0.02, 0.02) * turn(-90, 0, 0),
			{ { 0, e[2] }, { 0.05, e[2] }, { 0.06, 0.01 } },
			18,
			"FFFFFF"
		)
		scribble(
			head.matte,
			front * C(0, 0, -0.03),
			loop(e[1], 0.02, e[2], e[2], 16),
			0.1,
			if i == 1 then "E02F45" else "2F6BE0"
		)
		Sculpt.ball(head.matte, front * C(e[1] + 0.06, -0.02, -0.05), V(e[2], e[2] * 1.1, 0.1), ink, 9)
	end
	scribble(head.matte, front, { V2(-0.92, 0.3), V2(-0.6, 0.4), V2(-0.24, 0.26) }, 0.12, ink)
	scribble(head.matte, front, { V2(0.24, 0.32), V2(0.55, 0.36), V2(0.86, 0.2) }, 0.12, ink)
	-- Crayon lips around the window.
	scribble(head.matte, C(0, 0, -deep / 2 - 0.07), {
		V2(-0.7, 0.62),
		V2(-0.72, 0.1),
		V2(-0.7, -0.5),
		V2(-0.4, -0.7),
		V2(0.1, -0.72),
		V2(0.5, -0.66),
		V2(0.72, -0.42),
		V2(0.7, 0.2),
		V2(0.68, 0.62),
		V2(0, 0.64),
		V2(-0.7, 0.62),
	}, 0.12, "2FA85A")
	-- Knobs, an antenna from a spring and a paper windmill.
	for side = -1, 1, 2 do
		Sculpt.lathe(
			head.wet,
			C(side * (wide / 2 + 0.05), 0.35, 0.05) * turn(0, 0, side * -90),
			{ { 0, 0.42 }, { 0.16, 0.42 }, { 0.2, 0.3 }, { 0.42, 0.26 }, { 0.46, 0.01 } },
			16,
			if side == 1 then { "2F6BE0", "7CC4FF" } else { "E02F45", "FF9A8A" }
		)
	end
	local coil = {}
	for i = 0, 44 do
		local a = i / 44 * pi * 12
		coil[i + 1] = V(-0.5 + cos(a) * 0.17, 1.02 + i / 44 * 1.6, 0.1 + sin(a) * 0.17)
	end
	Sculpt.tube(head.metal, coil, flat(0.045), 5, { "8FA0C0", "F4F8FF" })
	Sculpt.ball(head.glow, C(-0.5, 2.82, 0.1), V(0.52, 0.52, 0.52), { "E02F45", "FF5A5A", "FF9A8A" }, 14)
	Sculpt.tube(head.matte, { V(0.6, 1.0, 0.1), V(0.72, 2.35, 0.1) }, flat(0.06), 6, "FFF6E0")
	local mill = set.on("head", "roll", V(0.72, 2.4, 0), 1)
	for i = 0, 3 do
		plump(
			mill.matte,
			C(0.72, 2.4, -0.06) * turn(0, 0, i * 90) * turn(0, 18, 0),
			{ V2(0, 0), V2(0.1, 0.36), V2(0.02, 0.74), V2(0.44, 0.66), V2(0.4, 0.26) },
			0.12,
			({ "FF5A6E", "FFC21F", "2FB87A", "3F8CF0" })[i + 1],
			"FFFFFF"
		)
	end
	Sculpt.ball(mill.wet, C(0.72, 2.4, -0.16), V(0.18, 0.18, 0.14), "FFFFFF", 8)

	-- Body: a parcel with tape, a drawn control panel and a heart.
	box(body.matte, C(0, 0.0, 0), V(2.5, 2.0, 1.72), kraft, pale)
	for side = -1, 1, 2 do
		box(body.matte, C(side * 0.66, -1.22, -0.9) * turn(-24, 0, 0), V(1.14, 0.62, 0.08), kraft, "FFDDA8")
		box(body.matte, C(side * 0.66, -1.22, 0.9) * turn(24, 0, 0), V(1.14, 0.62, 0.08), kraft, "FFDDA8")
	end
	box(body.matte, C(0.86, 0, 0), V(0.42, 2.03, 1.75), "F5E3A8", "FFF6D0")
	local chest = C(0, 0, -0.93)
	local heart = {}
	for i = 0, 22 do
		local a = i / 21 * pi * 2
		heart[i + 1] = V2(
			-0.55 + 0.024 * 16 * sin(a) ^ 3,
			0.4 + 0.024 * (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))
		)
	end
	scribble(body.matte, chest, heart, 0.13, "E02F45")
	for i = 0, 5 do
		local x = -0.8 + i * 0.1
		scribble(
			body.matte,
			chest,
			{ V2(x, 0.46 - i * 0.02), V2(x + 0.1, 0.24), V2(x + 0.02, 0.3 - i % 2 * 0.08) },
			0.08,
			"FF6A7E"
		)
	end
	-- A gauge that is always full.
	scribble(
		body.matte,
		chest,
		{ V2(0.02, 0.2), V2(0.06, 0.48), V2(0.28, 0.64), V2(0.5, 0.48), V2(0.56, 0.2), V2(0.02, 0.2) },
		0.1,
		"2F6BE0"
	)
	scribble(body.matte, chest, { V2(0.28, 0.24), V2(0.46, 0.44) }, 0.1, "E02F45")
	for i, tone in ipairs({ "E02F45", "FF9A1F", "FFD02E", "2FB87A", "3F8CF0" }) do
		local at = chest * C(-0.92 + i * 0.27, -0.28, 0.02) * turn(-90, 0, 0)
		Sculpt.lathe(body.wet, at, { { 0, 0.11 }, { 0.1, 0.11 }, { 0.14, 0.01 } }, 12, tone)
	end
	local rainbowLine = { "E02F45", "FF9A1F", "2FB87A", "3F8CF0" }
	for i, tone in ipairs(rainbowLine) do
		local y = -0.5 - i * 0.1
		scribble(
			body.matte,
			chest,
			{ V2(-0.9, y), V2(-0.4, y + 0.04), V2(0.1, y - 0.02), V2(0.58, y + 0.03) },
			0.09,
			tone
		)
	end
	-- Address label and stamp on the back.
	box(body.matte, C(-0.3, 0.2, 0.88), V(1.3, 0.86, 0.04), "FFFFFF")
	for i = 0, 2 do
		scribble(
			body.matte,
			C(-0.3, 0.42 - i * 0.22, 0.92),
			{ V2(-0.5, 0), V2(0, 0.02), V2(0.44 - i * 0.2, 0) },
			0.07,
			ink
		)
	end
	-- Pipes for arms and legs, boxes for hands and feet.
	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	for _, part in ipairs({ arm, leg }) do
		local ribs = {}
		for i = 0, 14 do
			ribs[i + 1] = { 0.54 - i / 14 * 1.08, if i % 2 == 0 then 0.44 else 0.53 }
		end
		Sculpt.lathe(part.metal, C(), ribs, 14, function(t)
			return Color3.fromHex(if math.floor(t * 14 + 0.5) % 2 == 0 then "7F8DAE" else "EEF3FF")
		end)
	end
	box(cuff.matte, C(0, -0.22, 0), V(1.24, 0.62, 1.24), kraft, pale)
	box(shin.matte, C(0, -0.14, 0), V(1.22, 0.74, 1.22), kraft, pale)
	scribble(shin.matte, C(0, -0.14, -0.64), loop(0, 0, 0.26, 0.2, 10), 0.1, "3F8CF0")
	scribble(
		cuff.matte,
		C(0, -0.22, -0.65),
		{ V2(-0.4, 0), V2(-0.2, 0.16), V2(0, -0.12), V2(0.2, 0.16), V2(0.4, 0) },
		0.1,
		"FF9A1F"
	)
	Sculpt.ball(hand.wet, C(0, 0.05, 0), V(1.0, 1.5, 1.0), { "E02F45", "FF7A6A" }, 12)
	box(foot.matte, C(0, 0.18, -0.24), V(1.3, 1.7, 1.75), kraft, pale)
	scribble(foot.matte, C(0, 0.2, -1.14), { V2(-0.4, 0.2), V2(0, -0.3), V2(0.4, 0.2) }, 0.12, "2FB87A")
	return set.pieces
end

-- One crayon along +Y of `at`.
local function crayon(set: any, at: CFrame, long: number, wide: number, dark: string, tone: string, light: string)
	Sculpt.lathe(set.matte, at, {
		{ 0, wide * 0.46 },
		{ long * 0.02, wide * 0.5 },
		{ long * 0.76, wide * 0.5 },
		{ long * 0.76, wide * 0.42 },
		{ long * 0.8, wide * 0.4 },
		{ long * 0.97, wide * 0.17 },
		{ long, wide * 0.1 },
		{ long * 1.005, 0.01 },
	}, 18, { dark, tone, tone, light, tone, light })
	for _, y in ipairs({ 0.09, 0.66 }) do
		ring(set.matte, at * C(0, long * y, 0), wide * 0.505, wide * 0.035, ink, 1, 18)
		ring(set.matte, at * C(0, long * (y + 0.03), 0), wide * 0.505, wide * 0.02, ink, 1, 18)
	end
end

-- Red paper, wax inside, no licence.
local function crayonRocket(): { Piece }
	local set = studio()
	local back = set.on("back")
	local main = C(0, -1.5, 0.95)
	crayon(back, main, 5.2, 1.5, "A8143A", "F0304A", "FF8A7A")
	-- A round window with a pilot.
	local pane = main * C(0, 2.35, 0.7)
	ring(back.metal, pane * turn(90, 0, 0), 0.42, 0.1, { "FFC845", "FFF0B8", "FFC845" }, 1, 20)
	Sculpt.ball(back.wet, pane * C(0, 0, -0.06), V(0.8, 0.8, 0.3), { "2F7BE0", "9CE0FF" }, 14)
	Sculpt.ball(back.matte, pane * C(0, -0.08, 0.02), V(0.5, 0.46, 0.34), { "FF9A3D", "FFC07A" }, 11)
	for side = -1, 1, 2 do
		eye(back, pane * C(side * 0.12, -0.02, 0.17) * turn(0, 180, 0), 0.16)
		cone(
			back.matte,
			pane * C(side * 0.17, 0.08, 0.05) * turn(0, 0, side * -16),
			0.24,
			0.17,
			{ "FF9A3D", "FFC07A" },
			5
		)
		-- Boosters.
		local small = C(side * 1.14, -1.5, 0.9)
		if side == 1 then
			crayon(back, small, 3.1, 0.84, "14509F", "2F8CF0", "9CD8FF")
		else
			crayon(back, small, 3.1, 0.84, "C97A0A", "FFC21F", "FFF08A")
		end
		Sculpt.tube(back.metal, { V(side * 0.6, -0.9, 0.95), V(side * 1.14, -0.9, 0.9) }, flat(0.12), 8, "DDE6F5")
		Sculpt.tube(back.metal, { V(side * 0.6, 0.3, 0.95), V(side * 1.14, 0.3, 0.9) }, flat(0.12), 8, "DDE6F5")
		-- Fins cut from green card.
		plump(back.matte, C(side * 1.5, -1.3, 0.9), {
			V2(0, 1.4),
			V2(side * 0.55, 0.7),
			V2(side * 0.95, -0.3),
			V2(side * 0.9, -0.7),
			V2(side * 0.45, -0.3),
			V2(0, -0.1),
		}, 0.18, "148A5A", "5FEBA8")
	end
	plump(
		back.matte,
		C(0, -1.3, 1.7) * turn(0, -90, 0),
		{ V2(0, 1.5), V2(0.6, 0.7), V2(1.0, -0.3), V2(0.94, -0.7), V2(0.45, -0.3), V2(0, -0.1) },
		0.18,
		"148A5A",
		"5FEBA8"
	)
	-- Straps.
	for side = -1, 1, 2 do
		Sculpt.tube(
			back.matte,
			Sculpt.curve({
				V(side * 0.62, -0.7, -1.02),
				V(side * 0.66, 0.4, -1.14),
				V(side * 0.66, 0.98, -0.6),
				V(side * 0.6, 0.7, 0.2),
			}, 10),
			flat(0.12),
			6,
			"3A3568",
			0.6
		)
	end
	-- Paper flames, each colour in front of the last.
	local fire = set.on("back", "hover", V(0, -1.6, 0.9), 1)
	for i, f in ipairs({ { 0, 1.35, 2.0 }, { 1.14, 0.78, 1.25 }, { -1.14, 0.78, 1.25 } }) do
		Sculpt.lathe(
			fire.glow,
			C(f[1], -1.5, 0.92),
			{
				{ 0, f[2] * 0.34 },
				{ -f[3] * 0.2, f[2] * 0.56 },
				{ -f[3] * 0.5, f[2] * 0.42 },
				{ -f[3] * 0.8, f[2] * 0.17 },
				{ -f[3], 0.01 },
			},
			18,
			{ "FFF27A", "FFD02E", "FF9A1F", "FF5A1F", "E8283A" },
			function(t, a)
				return 1 + 0.2 * sin(a * 6 + i) * t, if t > 0.4 then sin(a * 3) * 0.12 * t else 0
			end
		)
	end
	-- Doodled stars around the nose.
	local sky = set.on("back", "spin", V(0, 3.1, 0.95), 1)
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		star(
			sky.glow,
			C(sin(a) * 1.5, 3.0 + sin(i * 2) * 0.25, 0.95 - cos(a) * 1.5) * turn(0, -math.deg(a), i * 20),
			0.5,
			({ "FFC21F", "FF7AC4", "3FB8FF" })[i % 3 + 1]
		)
	end
	return set.pieces
end

-- Operators only. One half orange and one half blue, like every drawing in the game.
local function operatorOutfit(): { Piece }
	local set = studio()
	local head, body = set.on("head"), set.on("torso")
	local halves = {
		[-1] = { "FF5A2B", "FF9A3D", "FFD08A", "7A2408" },
		[1] = { "1F6BF0", "4FA8FF", "B0E4FF", "0E2F7A" },
	}
	local night, coal = "14102E", "2E2760"
	local gold = { "B8720F", "F0AE2E", "FFDF8A" }
	-- A headset, because somebody has to answer.
	local band = {}
	for i = 0, 16 do
		local a = rad(-98 + i / 16 * 196)
		band[i + 1] = V(sin(a) * 0.86, 0.1 + cos(a) * 0.84, 0.05)
	end
	Sculpt.tube(head.wet, band, flat(0.12), 8, { coal, "5A4CB0", coal }, 0.7)
	for side = -1, 1, 2 do
		local tones = halves[side]
		local cup = C(side * 0.8, -0.02, 0.05) * turn(0, 0, side * -90)
		Sculpt.lathe(
			head.wet,
			cup,
			{ { -0.12, 0.34 }, { 0, 0.44 }, { 0.16, 0.46 }, { 0.26, 0.38 }, { 0.28, 0.01 } },
			20,
			{ night, coal, coal, night }
		)
		ring(head.glow, cup * C(0, 0.24, 0), 0.32, 0.055, tones[2], 1, 20)
		Sculpt.ball(head.glow, cup * C(0, 0.27, 0), V(0.3, 0.1, 0.3), { tones[1], tones[3] }, 10)
	end
	Sculpt.tube(
		head.wet,
		Sculpt.curve({ V(0.86, -0.2, -0.1), V(0.84, -0.56, -0.5), V(0.42, -0.62, -0.86) }, 9),
		flat(0.045),
		6,
		coal
	)
	Sculpt.ball(head.glow, C(0.38, -0.62, -0.88), V(0.24, 0.17, 0.17), { "4FA8FF", "D6F0FF" }, 9)
	-- The crown floats, and a ring of colour turns around it.
	local crown = set.on("head", "hover", V(0, 1.9, 0), 1)
	Sculpt.lathe(
		crown.metal,
		C(0, 1.42, 0.02),
		{
			{ 0, 0.86 },
			{ 0.1, 0.94 },
			{ 0.24, 0.86 },
			{ 0.5, 0.92 },
			{ 0.24, 0.76 },
			{ 0.02, 0.74 },
		},
		40,
		{ "A8620E", "E8A62A", "D98A1F", "FFD25A", "A8620E", "6B3A08" },
		function(t, a)
			local peak = if t > 0.5 and t < 0.7 then math.abs(cos(a * 2.5)) ^ 1.5 * 0.95 else 0
			return 1 + (if peak > 0 then peak * 0.14 else 0), peak
		end
	)
	for i = 0, 4 do
		local a = i / 5 * pi * 2
		local way = V(sin(a), 0, -cos(a))
		local tones = halves[if sin(a) < -0.01 then -1 else 1]
		if i == 0 then
			tones = { "D9209A", "FF7AD0", "FFD0F0" }
		end
		Sculpt.gem(
			crown.gem,
			aim(V(0, 2.86, 0.02) + way * 1.04, V(0, 1, 0)),
			0.46,
			0.34,
			0.34,
			0.5,
			6,
			tones[1],
			tones[3]
		)
		Sculpt.gem(
			crown.gem,
			C(V(0, 1.5, 0.02) + way * 0.92) * turn(0, -math.deg(a), 0),
			if i == 0 then 0.5 else 0.34,
			if i == 0 then 0.36 else 0.24,
			0.2,
			0.5,
			6,
			tones[1],
			tones[3]
		)
	end
	local halo = set.on("head", "spin", V(0, 2.1, 0), 1)
	for i = 0, 23 do
		local a0, a1 = i / 24 * pi * 2, (i + 0.72) / 24 * pi * 2
		local r = 1.72
		Sculpt.tube(halo.glow, {
			V(sin(a0) * r, 2.1 + sin(a0 * 3) * 0.06, -cos(a0) * r),
			V(sin(a1) * r, 2.1 + sin(a1 * 3) * 0.06, -cos(a1) * r),
		}, flat(0.075), 6, ({ "FF4D6A", "FF9A1F", "FFD02E", "2FD08A", "3FA8FF", "A05CFF" })[i // 4 + 1])
	end

	-- A black coat, split by a zip of light.
	Sculpt.lathe(body.wet, C(), {
		{ 1.06, 0.5 },
		{ 0.94, 0.82, 0.72 },
		{ 0.74, 1.1, 0.64 },
		{ 0.36, 1.16, 0.64 },
		{ 0, 1.08, 0.64 },
		{ -0.4, 1.0, 0.68 },
		{ -0.8, 1.02, 0.72 },
	}, 26, { coal, night, coal, night })
	local coat = set.on("torso", nil, nil, nil, -0.7)
	for side = -1, 1, 2 do
		local tones = halves[side]
		-- Chest plate.
		plump(body.metal, C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0), {
			V2(side * -0.44, 0.5),
			V2(side * 0.1, 0.52),
			V2(side * 0.5, 0.34),
			V2(side * 0.46, -0.1),
			V2(side * 0.2, -0.46),
			V2(side * -0.44, -0.66),
		}, 0.3, tones[1], tones[2])
		Sculpt.tube(body.metal, {
			C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0) * V(side * 0.12, 0.52, -0.04),
			C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0) * V(side * 0.5, 0.34, -0.04),
			C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0) * V(side * 0.46, -0.1, -0.04),
			C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0) * V(side * 0.2, -0.46, -0.04),
			C(side * 0.54, 0.28, -0.7) * turn(0, side * -14, 0) * V(side * -0.44, -0.66, -0.04),
		}, flat(0.055), 6, gold)
		-- High collar.
		Sculpt.sheet(
			body.wet,
			6,
			5,
			0.09,
			function(u, v)
				local a = rad(78 + u * 98)
				local r = 0.72 + v * 0.34
				return V(side * sin(a) * r, 0.86 + v * (0.86 - u * 0.1), -cos(a) * r * 0.92 + 0.06)
			end,
			if side == 1 then { tones[1], tones[2] } else { night, coal },
			if side == 1 then { night, coal } else { tones[1], tones[2] }
		)
		-- Shoulder plates in three steps with a blade of light.
		for i = 2, 0, -1 do
			Sculpt.ball(
				if i == 1 then body.metal else body.wet,
				C(side * (1.14 + i * 0.22), 0.94 - i * 0.18, 0) * turn(0, 0, side * -(14 + i * 14)),
				V(1.26, 0.56, 1.5 - i * 0.12),
				if i == 1 then gold elseif i == 0 then { tones[1], tones[2], tones[3] } else { night, coal },
				16
			)
		end
		Sculpt.gem(
			body.gem,
			aim(V(side * 1.32, 1.1, 0), V(side * 0.7, 1, 0.1)),
			1.5,
			0.44,
			0.3,
			0.3,
			4,
			tones[1],
			tones[3]
		)
		-- Tails of the coat: long at the back, open at the front.
		local function tailcoat(u: number, v: number): Vector3
			local a = rad(26 + u * 152)
			local r = 0.98 + v ^ 1.3 * 0.95 + sin(u * pi * 6) * 0.07 * v
			local long = 1.5 + sin(u * pi / 2) ^ 2 * 0.72
			return V(side * sin(a) * r, -0.68 - v * long, -cos(a) * r * (0.72 + v * 0.14))
		end
		local dark, lit = { night, coal, night }, { tones[4], tones[1], tones[2] }
		Sculpt.sheet(coat.wet, 16, 7, 0.08, tailcoat, if side == 1 then dark else lit, if side == 1 then lit else dark)
		local hem = {}
		for i = 0, 6 do
			table.insert(hem, tailcoat(0, i / 6))
		end
		for i = 1, 18 do
			table.insert(hem, tailcoat(i / 18, 1))
		end
		Sculpt.tube(coat.glow, hem, flat(0.075), 6, { tones[2], tones[3], tones[2] })
	end
	-- The badge: a coin cut in two.
	local badge = C(0, -0.66, -0.84)
	ring(body.metal, badge * turn(90, 0, 0), 0.4, 0.09, gold, 1, 24)
	for side = -1, 1, 2 do
		local arc = { V2(0, -0.36) }
		for i = 0, 10 do
			local a = i / 10 * pi
			table.insert(arc, V2(side * sin(a) * 0.36, -cos(a) * 0.36))
		end
		plump(body.glow, badge * C(side * 0.02, 0, 0), arc, 0.22, halves[side][1], halves[side][2])
	end
	star(body.metal, badge * C(0, 0, -0.14), 0.42)
	Sculpt.tube(body.glow, { V(0, 0.8, -0.74), V(0, -0.2, -0.86) }, flat(0.05), 6, { "FFFFFF", "FFE27A" })

	-- An eraser the size of a suitcase. It has never been needed, everybody is very polite.
	local grip = C(-0.2, -0.1, 1.05) * turn(0, 0, -36)
	Sculpt.tube(body.wet, { grip * V(0, -2.5, 0), grip * V(0, 2.4, 0) }, flat(0.16), 10, { night, coal, night })
	for i = 0, 8 do
		ring(body.metal, grip * C(0, -2.1 + i * 0.2, 0) * turn(16, 0, 0), 0.17, 0.045, gold, 1, 12)
	end
	Sculpt.gem(body.gem, grip * C(0, -2.4, 0) * turn(180, 0, 0), 0.7, 0.42, 0.42, 0.4, 6, "D9209A", "FFD0F0")
	local block = grip * C(0, 3.0, 0)
	box(body.matte, block * C(-0.98, 0, 0), V(0.96, 1.36, 1.2), "D9307A", "FF7FB0")
	box(body.matte, block * C(0.98, 0, 0), V(0.96, 1.36, 1.2), "2558D0", "5AA0FF")
	box(body.matte, block, V(1.02, 1.46, 1.3), "B8720F", "F5B83A")
	for side = -1, 1, 2 do
		box(body.matte, block * C(side * 1.42, 0, 0), V(0.14, 1.48, 1.32), "B8720F", "F5B83A")
	end
	star(body.glow, block * C(0, 0, 0.72), 0.8)
	star(body.glow, block * C(0, 0, -0.72), 0.8)

	-- The pointer that decides everything hovers beside the shoulder.
	local pointer = set.on("torso", "hover", V(-2.5, 1.7, -0.4), -1)
	local spot = C(-2.95, 1.7, -0.4) * turn(0, 12, 0)
	local arrow = { V2(-0.42, 0.9), V2(-0.42, -0.6), V2(-0.06, -0.27), V2(0.7, -0.22) }
	Sculpt.tube(pointer.metal, { spot * V(0.06, -0.1, 0), spot * V(0.38, -0.92, 0) }, flat(0.21), 8, gold)
	Sculpt.tube(pointer.matte, { spot * V(0.06, -0.1, -0.1), spot * V(0.36, -0.86, -0.1) }, flat(0.15), 8, "FFFFFF")
	Sculpt.puff(pointer.matte, spot, arrow, 0.5, "FFE9C4", "FFFFFF")
	local edge = {}
	for i = 0, #arrow do
		local p = arrow[i % #arrow + 1]
		edge[i + 1] = spot * V(p.X, p.Y, 0)
	end
	Sculpt.tube(pointer.metal, edge, flat(0.085), 6, gold)

	local arm, cuff, hand = set.on("arm"), set.on("cuff"), set.on("hand")
	local leg, shin, foot = set.on("leg"), set.on("shin"), set.on("foot")
	limb(arm.wet, { coal, night })
	limb(leg.wet, { night, coal })
	Sculpt.lathe(cuff.metal, C(), { { 0.1, 0.52 }, { 0, 0.6 }, { -0.4, 0.68 }, { -0.46, 0.6 } }, 16, gold)
	ring(cuff.glow, C(0, 0.12, 0), 0.54, 0.05, { "FF9A3D", "FFD02E", "4FA8FF", "FF7AD0", "FF9A3D" }, 1, 20)
	Sculpt.gem(cuff.gem, C(0, -0.42, -0.6), 0.44, 0.34, 0.2, 0.5, 6, "D9209A", "FFD0F0")
	Sculpt.ball(hand.matte, C(0, 0.05, 0), V(1.06, 1.6, 1.06), { "FFFFFF", "FFF3D6" }, 12)
	Sculpt.lathe(shin.metal, C(), { { 0.34, 0.6 }, { 0.26, 0.64 }, { 0.16, 0.56 } }, 16, gold)
	ring(shin.glow, C(0, -0.12, 0), 0.52, 0.05, { "4FA8FF", "FF7AD0", "FF9A3D", "FFD02E", "4FA8FF" }, 1, 20)
	Sculpt.ball(foot.wet, C(0, 0.1, -0.2), V(1.24, 1.8, 1.7), { night, coal }, 12)
	Sculpt.ball(foot.metal, C(0, 0.0, -0.78), V(1.0, 1.1, 0.7), gold, 10)
	return set.pieces
end

local function spray(host: string, at: Vector3, box_: Vector3, look: string, tones: { string }, more: any): Kit.Spark
	return {
		host = host,
		at = at,
		box = box_,
		look = look,
		tones = tones,
		rate = more.rate or 8,
		size = more.size or 0.5,
		life = more.life or 1.2,
		speed = more.speed or 0.4,
		rise = more.rise,
	}
end

Kid.sparks = {
	shark = {
		spray(
			"torso",
			V(0, 0.4, 0),
			V(3.6, 3, 3.4),
			"drop",
			{ "FFFFFF", "9CE0FF" },
			{ rate = 8, size = 0.4, life = 1.6, rise = 1.6 }
		),
	},
	crayonRocket = {
		spray(
			"back",
			V(0, -3.4, 0.92),
			V(0.7, 0.2, 0.5),
			"flame",
			{ "FFE27A", "FF5A2B" },
			{ rate = 16, size = 0.8, life = 0.6, rise = -5 }
		),
	},
	operator = {
		spray(
			"torso",
			V(0, 0.4, 0),
			V(4.4, 5, 4.4),
			"glint",
			{ "FFE27A", "FFFFFF" },
			{ rate = 12, size = 0.6, life = 0.9, rise = 0.8 }
		),
		spray(
			"head",
			V(0, 2.1, 0),
			V(3, 0.4, 3),
			"star",
			{ "FF9A3D", "4FA8FF" },
			{ rate = 6, size = 0.4, life = 1.2, rise = 0.6 }
		),
	},
} :: { [string]: { Kit.Spark } }

Kid.ribbons = {} :: { [string]: { Kit.Ribbon } }

Kid.build = {
	shark = sharkOutfit,
	boxRobot = boxRobot,
	crayonRocket = crayonRocket,
	operator = operatorOutfit,
} :: { [string]: () -> { Piece } }

return Kid
