--!strict
-- A different crest behind every showpiece title. Each is painted once on the player's device.
local Stencil = require(if script then script.Parent.Stencil else "./Stencil")
local funny = require(if script then script.Parent.FunCrests else "./FunCrests")
local kids = require(if script then script.Parent.KidCrests else "./KidCrests")
local Crests = {}
local V2 = Vector2.new
local poly, box, oval, stroke = Stencil.poly, Stencil.box, Stencil.oval, Stencil.stroke
local star, bend = Stencil.star, Stencil.bend
local sin, cos, pi = math.sin, math.cos, math.pi

export type Crest = {
	-- Letters: colours, outline, tilt in degrees and size.
	text: { string },
	line: string,
	size: number,
	turn: number?,
	-- Room for the letters around the middle of the crest.
	room: number,
	drop: number?,
	paint: (Stencil.Sheet) -> (),
}

-- Every crest fills the same frame, so name plates stay in line.
Crests.width, Crests.height = 340, 156

local function flip(points: { Vector2 }): { Vector2 }
	local other = {}
	for i, p in ipairs(points) do
		other[i] = V2(-p.X, p.Y)
	end
	return other
end

local function both(points: { Vector2 }, action: ({ Vector2 }, number) -> ())
	action(points, 1)
	action(flip(points), -1)
end

local function sparkle(s: any, x: number, y: number, wide: number, glow: string)
	poly(s, star(x, y, 4, wide, 0.2), { fill = { "FFFFFF" }, glow = glow, reach = wide * 0.35 })
end

local function heart(x: number, y: number, w: number): { Vector2 }
	local points = {}
	for i = 0, 59 do
		local t = i / 60 * pi * 2
		local hx = 16 * sin(t) ^ 3
		local hy = -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		points[i + 1] = V2(x + hx * w / 32, y + hy * w / 32)
	end
	return points
end

local function crown(s: any, x: number, y: number, w: number)
	local h = w * 0.62
	local shape = {
		V2(x - w * 0.42, y + h * 0.5),
		V2(x - w * 0.52, y - h * 0.28),
		V2(x - w * 0.24, y + h * 0.05),
		V2(x, y - h * 0.62),
		V2(x + w * 0.24, y + h * 0.05),
		V2(x + w * 0.52, y - h * 0.28),
		V2(x + w * 0.42, y + h * 0.5),
	}
	poly(
		s,
		shape,
		{ fill = { "FFF6C4", "FFC83D", "E08A12" }, line = "6B3208", wide = 2.4, bevel = 4, glow = "FFE27A", reach = 9 },
		1
	)
	for i, spot in ipairs({ V2(-0.52, -0.28), V2(0, -0.62), V2(0.52, -0.28) }) do
		oval(
			s,
			x + spot.X * w,
			y + spot.Y * h,
			w * 0.17,
			w * 0.17,
			{ fill = { "FFFFFF", if i == 2 then "FF4D7E" else "3FB8FF" }, line = "6B3208", wide = 1.8 }
		)
	end
	box(s, x, y + h * 0.42, w * 0.84, h * 0.2, 2, { fill = { "FFE58A", "D98A1F" }, line = "6B3208", wide = 1.4 })
	for i = -1, 1 do
		oval(
			s,
			x + i * w * 0.25,
			y + h * 0.42,
			w * 0.11,
			w * 0.09,
			{ fill = { if i == 0 then "FF5A7E" else "4FE3C0" } }
		)
	end
end

local all: { [string]: Crest } = {}

-- A wanted eraser on the run. It has rubbed out half of a pencil line.
all.eraserThief = {
	text = { "FFFFFF", "FFF0F5" },
	line = "3A1838",
	size = 27,
	turn = -2,
	room = 176,
	drop = 8,
	paint = function(s)
		local scribble = {}
		for i = 0, 26 do
			scribble[i + 1] = V2(-164 + i * 3.6, 34 + sin(i * 1.5) * 9)
		end
		stroke(s, scribble, 4, 1.4, { fill = { "4A4763" }, line = "FFFFFF", wide = 1.6 })
		local dust = {
			{ -118, -12, 9 },
			{ -132, 6, 6 },
			{ 126, 36, 9 },
			{ 142, 24, 6 },
			{ 150, 40, 5 },
			{ -108, 44, 7 },
			{ 134, -10, 5 },
		}
		for _, d in ipairs(dust) do
			oval(s, d[1], d[2], d[3] * 1.3, d[3], { fill = { "FFD0DE", "FF8FB2" }, line = "3A1838", wide = 1.6 }, d[1])
		end
		-- Side of the block, then its face and paper sleeve.
		box(s, 3, 17, 224, 50, 13, { fill = { "C24A78", "8F2F5E" }, line = "3A1838", wide = 3.4 }, 0.16)
		box(s, 0, 8, 224, 48, 13, { fill = { "FFB9CF", "FF8FB2", "F56A98" }, bevel = 5, gloss = 0.22 }, 0.16)
		local sleeve = { V2(22, -16), V2(118, -16), V2(110, 32), V2(14, 32) }
		poly(s, sleeve, { fill = { "5AA2FF", "2F6BE0" }, line = "3A1838", wide = 1.8, bevel = 4 })
		poly(s, { V2(30, -16), V2(38, -16), V2(30, 32), V2(22, 32) }, { fill = { "FFFFFF", "D5E6FF" } })
		poly(s, { V2(94, -16), V2(100, -16), V2(92, 32), V2(86, 32) }, { fill = { "FFFFFF", "D5E6FF" } })
		-- The face peeks over the top with a bandit's mask.
		oval(s, 0, -26, 72, 58, { fill = { "FFC9DA", "FF8FB2" }, line = "3A1838", wide = 3, bevel = 5 })
		local mask = bend({
			V2(-37, -34),
			V2(-18, -42),
			V2(0, -36),
			V2(18, -42),
			V2(37, -34),
			V2(30, -20),
			V2(12, -19),
			V2(0, -26),
			V2(-12, -19),
			V2(-30, -20),
		}, 4, true)
		poly(s, mask, { fill = { "4A3B66", "1E1633" }, line = "140D26", wide = 1.2 })
		both({ V2(35, -33), V2(52, -42), V2(47, -31), V2(55, -25), V2(35, -27) }, function(tie, side)
			if side == 1 then
				poly(s, tie, { fill = { "4A3B66", "1E1633" }, line = "140D26", wide = 1.2 })
			end
		end)
		for side = -1, 1, 2 do
			oval(s, side * 16, -30, 15, 13, { fill = { "FFFFFF" } }, side * 12)
			oval(s, side * 16 + 3, -30, 6.5, 9, { fill = { "140D26" } })
			oval(s, side * 16 + 4.4, -32.4, 2.4, 2.6, { fill = { "FFFFFF" } })
		end
		sparkle(s, 118, -26, 16, "FFFFFF")
	end,
}

-- A torn page somebody walked over with paint on their feet.
all.footArt = {
	-- The engine tints the outline with the letters' colours, so outlines have to stay dark.
	text = { "FFE27A", "FF9A3D", "FF6A7F" },
	line = "3A1D4A",
	size = 25,
	turn = 1.5,
	room = 176,
	drop = 4,
	paint = function(s)
		local function splat(x: number, y: number, r: number, tone: string, light: string)
			local points = {}
			for i = 0, 15 do
				local a = i / 16 * pi * 2
				local far = r * (if i % 2 == 0 then 1.05 + 0.4 * sin(i * 2.7 + x) else 0.66)
				points[i + 1] = V2(x + cos(a) * far, y + sin(a) * far)
			end
			poly(s, bend(points, 3, true), { fill = { light, tone }, line = "2B2845", wide = 2.4, bevel = 4 })
		end
		splat(-116, 4, 34, "1E8FE8", "7CCBFF")
		splat(118, 0, 33, "1FB57A", "8CF0C0")
		splat(72, -38, 14, "F5A81C", "FFE27A")
		splat(-66, 46, 12, "E0478F", "FFA6D0")
		-- Ragged paper.
		local page = {}
		for i = 0, 22 do
			table.insert(page, V2(-104 + i * 9.4, -25 + (if i % 2 == 0 then -2.6 else 2) + sin(i) * 1.6))
		end
		for i = 0, 5 do
			table.insert(page, V2(106 + (if i % 2 == 0 then 3 else -3), -18 + i * 9))
		end
		for i = 22, 0, -1 do
			table.insert(page, V2(-104 + i * 9.4, 34 + (if i % 2 == 0 then 3 else -2) + cos(i * 1.3) * 1.6))
		end
		for i = 5, 0, -1 do
			table.insert(page, V2(-107 + (if i % 2 == 0 then -3 else 3), -18 + i * 9))
		end
		local lower = {}
		for i, p in ipairs(page) do
			lower[i] = p + V2(3, 5)
		end
		poly(s, lower, { fill = { "2B2845" }, alpha = 0.4 })
		poly(s, page, { fill = { "FFFFFF", "FFF6DE", "F7E6BE" }, line = "2B2845", wide = 2.8 })
		for i = 0, 4 do
			box(s, 0, -13 + i * 10, 200, 1.3, 0.5, { fill = { "9CC8F5" }, alpha = 0.75 })
		end
		box(s, -88, 4, 1.8, 54, 0.6, { fill = { "FF7A8A" }, alpha = 0.8 })
		-- Bare feet, left and right.
		local function foot(x: number, y: number, turn: number, side: number, tones: { string })
			local a = math.rad(turn)
			local function at(px: number, py: number): Vector2
				return V2(x + (px * cos(a) - py * sin(a)) * 1, y + px * sin(a) + py * cos(a))
			end
			local sole = bend({
				at(-9 * side, -14),
				at(0, -18),
				at(11 * side, -14),
				at(12 * side, -2),
				at(7 * side, 10),
				at(8 * side, 21),
				at(0, 26),
				at(-8 * side, 21),
				at(-6 * side, 8),
				at(-10 * side, -4),
			}, 4, true)
			poly(s, sole, { fill = tones, line = "2B2845", wide = 2.4, bevel = 4 })
			for i = 0, 4 do
				local spot = at((-10 + i * 5.6) * side, -25 + i * i * 0.7)
				oval(
					s,
					spot.X,
					spot.Y,
					9.5 - i * 1.1,
					11 - i * 1.2,
					{ fill = tones, line = "2B2845", wide = 2, bevel = 2.5 },
					turn
				)
			end
		end
		foot(-119, 6, -18, 1, { "FFB55A", "FF7A2B" })
		foot(121, 4, 20, -1, { "FF9AC4", "F0478F" })
		-- Sticky tape.
		poly(
			s,
			{ V2(-70, -36), V2(-38, -30), V2(-41, -17), V2(-73, -23) },
			{ fill = { "FFF3B0", "F5D96A" }, alpha = 0.88, line = "B8942E", wide = 0.8 }
		)
		poly(
			s,
			{ V2(48, 27), V2(80, 22), V2(82, 34), V2(50, 39) },
			{ fill = { "C9F5E6", "7FDCC0" }, alpha = 0.9, line = "3D937A", wide = 0.8 }
		)
	end,
}

-- A nebula with a golden orbit that passes behind and in front of the name.
all.galaxyTitle = {
	text = { "FFFFFF", "E9D6FF", "9FE9FF" },
	line = "1B0F4F",
	size = 27,
	room = 176,
	paint = function(s)
		Stencil.haze(s, 0, 4, 336, 118, "6A3BFF", 0.75)
		local function orbit(from: number, to: number, wide: number)
			local path = {}
			for i = 0, 15 do
				local a = math.rad(from + (to - from) * i / 15)
				local x, y = cos(a) * 152, sin(a) * 34
				path[i + 1] = V2(x * 0.985 + y * 0.17, y - x * 0.17 + 2)
			end
			stroke(
				s,
				path,
				wide,
				wide,
				{ fill = { "FFF6C4", "FFC83D" }, line = "5A2E0A", wide = 1.4, glow = "FFD75E", reach = 6 }
			)
		end
		orbit(180, 360, 2.6)
		local cloud = {}
		for i = 0, 53 do
			local a = i / 54 * pi * 2
			local puff = 0.94 + 0.13 * math.abs(sin(a * 4.5 + 0.4))
			cloud[i + 1] = V2(cos(a) * 126 * puff, 4 + sin(a) * 36 * puff)
		end
		poly(s, cloud, {
			fill = { "1A0F5C", "5A2FD0", "C04BE0", "FF7AD0" },
			angle = 62,
			line = "140A3E",
			wide = 3.4,
			bevel = 7,
			glow = "B06BFF",
			reach = 9,
		})
		Stencil.haze(s, -56, -6, 110, 40, "3FB8FF", 0.7)
		Stencil.haze(s, 54, 14, 116, 40, "FFB0EC", 0.7)
		Stencil.haze(s, 14, -14, 130, 26, "A98BFF", 0.6)
		Stencil.haze(s, -24, 24, 110, 24, "FF8AD8", 0.7)
		for i = 0, 25 do
			local x, y = sin(i * 12.9) * 110, 4 + sin(i * 78.2) * 27 * (1 - math.abs(sin(i * 12.9)) * 0.45)
			oval(s, x, y, 1.5 + i % 3 * 0.8, 1.5 + i % 3 * 0.8, { fill = { "FFFFFF" }, alpha = 0.9 })
		end
		-- A ringed planet and its small neighbour.
		oval(s, -124, -6, 52, 52, {
			fill = { "FFE3A8", "FF9A5A", "E0457E" },
			angle = 30,
			line = "3D0F3E",
			wide = 3,
			bevel = 12,
			glow = "FF9A5A",
			reach = 10,
		})
		stroke(s, { V2(-145, -14), V2(-124, -9), V2(-102, -11) }, 4, 3, { fill = { "FFD08A" }, alpha = 0.7 })
		stroke(s, { V2(-144, 3), V2(-122, 8), V2(-105, 5) }, 3, 4, { fill = { "FFC07A" }, alpha = 0.6 })
		local belt = {}
		for i = 0, 22 do
			local a = math.rad(-14 + i / 22 * 208)
			belt[i + 1] = V2(-124 + cos(a) * 42 + sin(a) * 3, -6 + sin(a) * 9 - cos(a) * 12)
		end
		stroke(s, belt, 5, 5, { fill = { "E9FBFF", "8FD8FF" }, line = "3D0F3E", wide = 2 })
		orbit(-14, 166, 3.4)
		oval(s, 128, 20, 24, 24, {
			fill = { "D6FBFF", "4FC8FF", "2F5FE0" },
			angle = 30,
			line = "140A3E",
			wide = 2.6,
			bevel = 7,
			glow = "4FC8FF",
			reach = 9,
		})
		-- A falling star.
		stroke(
			s,
			{ V2(66, -50), V2(100, -42), V2(136, -28) },
			1,
			9,
			{ fill = { "7CE7FF", "FFFFFF" }, angle = 90, glow = "7CE7FF", reach = 7 }
		)
		poly(s, star(138, -27, 5, 29, 0.5, 14), {
			fill = { "FFFFFF", "FFE27A", "FFB52E" },
			line = "5A2E0A",
			wide = 2.4,
			bevel = 4,
			glow = "FFE27A",
			reach = 10,
		}, 1)
		sparkle(s, -62, -42, 20, "BFF6FF")
		sparkle(s, 34, -40, 14, "FFC2F0")
		sparkle(s, 88, 50, 18, "BFF6FF")
		sparkle(s, -80, 48, 13, "FFE27A")
	end,
}

-- Rainbow dragon wings, horns and a plate of scales.
all.dragonTitle = {
	text = { "FFFDE0", "FFE04A", "FF9A1F" },
	line = "5A0A24",
	size = 28,
	room = 170,
	drop = 6,
	paint = function(s)
		local tones = { "FF4D5E", "FF8A2B", "FFD02E", "3FD27F", "2FB4FF" }
		local lights = { "FF9A9A", "FFC07A", "FFF08A", "9CF5BE", "9CDFFF" }
		local wrist = V2(118, -30)
		local tips = { V2(158, -60), V2(168, -26), V2(162, 6), V2(146, 32), V2(122, 48), V2(92, 44) }
		for side = -1, 1, 2 do
			for i = 1, 5 do
				local a, b = tips[i], tips[i + 1]
				local inner = (a + b) / 2 + (wrist - (a + b) / 2) * 0.24
				local skin = { V2(wrist.X * side, wrist.Y), V2(a.X * side, a.Y) }
				for k = 1, 5 do
					local t = k / 6
					local p = a * ((1 - t) ^ 2) + inner * (2 * t * (1 - t)) + b * (t ^ 2)
					table.insert(skin, V2(p.X * side, p.Y))
				end
				table.insert(skin, V2(b.X * side, b.Y))
				table.insert(skin, V2(76 * side, 26))
				poly(s, skin, { fill = { lights[i], tones[i] }, line = "5A0A24", wide = 2.4, bevel = 5 })
			end
			for _, tip in ipairs(tips) do
				stroke(
					s,
					{ V2(wrist.X * side, wrist.Y), V2(tip.X * side, tip.Y) },
					5,
					2,
					{ fill = { "E03A4E", "9C1838" }, line = "5A0A24", wide = 1.4 }
				)
			end
			stroke(
				s,
				{ V2(80 * side, 14), V2(98 * side, -12), V2(wrist.X * side, wrist.Y) },
				11,
				7,
				{ fill = { "FF6A5A", "B3183F" }, line = "5A0A24", wide = 2.2, bevel = 3 }
			)
			poly(
				s,
				{ V2(112 * side, -30), V2(122 * side, -58), V2(125 * side, -28) },
				{ fill = { "FFFBE0", "FFC83D" }, line = "5A0A24", wide = 2, bevel = 3 }
			)
			-- Horns.
			local horn = bend({
				V2(20 * side, -18),
				V2(34 * side, -34),
				V2(40 * side, -48),
				V2(36 * side, -63),
				V2(52 * side, -48),
				V2(52 * side, -30),
				V2(42 * side, -14),
			}, 4, true)
			poly(s, horn, { fill = { "FFFBE0", "FFC83D", "D9781A" }, line = "5A0A24", wide = 2.6, bevel = 5 })
		end
		-- Fire licks up behind the plate.
		local fire = { V2(-104, 22) }
		for i = 0, 10 do
			local x = -94 + i * 18.8
			local h = 24 + (1 - math.abs(i - 5) / 5) * 10 + (if i % 2 == 0 then 8 else 0)
			table.insert(fire, V2(x - 7, -h + 12))
			table.insert(fire, V2(x + 3, -h - 4))
			table.insert(fire, V2(x + 9, -h + 14))
		end
		table.insert(fire, V2(104, 22))
		poly(s, fire, {
			fill = { "FFF08A", "FFA02E", "FF5A1F", "E02F45" },
			line = "5A0A24",
			wide = 2.6,
			glow = "FF8A2B",
			reach = 9,
		}, 0.6)
		local plate = bend({
			V2(-106, -8),
			V2(-60, -18),
			V2(0, -21),
			V2(60, -18),
			V2(106, -8),
			V2(114, 10),
			V2(98, 27),
			V2(50, 33),
			V2(0, 38),
			V2(-50, 33),
			V2(-98, 27),
			V2(-114, 10),
		}, 4, true)
		poly(s, plate, { fill = { "FF5A4A", "D9223F", "8F1238" }, line = "FFC83D", wide = 3, bevel = 6 })
		for row = 0, 3 do
			for i = -7, 7 do
				local x, y = i * 14 + (if row % 2 == 0 then 0 else 7), -8 + row * 11
				if math.abs(x) < 98 - math.abs(y - 8) * 0.9 then
					stroke(
						s,
						{ V2(x - 6, y - 1), V2(x - 3, y + 4), V2(x, y + 5.4), V2(x + 3, y + 4), V2(x + 6, y - 1) },
						1.4,
						1.4,
						{ fill = { "FF9A7A" }, alpha = 0.5 }
					)
				end
			end
		end
		-- The dragon looks over the plate.
		local brow = bend(
			{ V2(-30, -22), V2(-24, -38), V2(0, -46), V2(24, -38), V2(30, -22), V2(16, -14), V2(0, -10), V2(-16, -14) },
			4,
			true
		)
		poly(s, brow, { fill = { "FF7A5A", "E02F45", "A8163A" }, line = "5A0A24", wide = 2.8, bevel = 6 })
		for side = -1, 1, 2 do
			local eye =
				{ V2(5 * side, -24), V2(12 * side, -33), V2(23 * side, -34), V2(20 * side, -25), V2(12 * side, -21) }
			poly(
				s,
				eye,
				{ fill = { "FFFDC4", "FFD02E", "FF8A1F" }, line = "3A0618", wide = 1.8, glow = "FFE93F", reach = 6 },
				0.4
			)
			oval(s, 14 * side, -27.6, 3.2, 10, { fill = { "2B0A1E" } })
			oval(s, 5 * side, -16, 4, 3, { fill = { "5A0A24" } })
		end
	end,
}

-- A slab of cut crystal with clusters growing out of both ends.
all.crystalTitle = {
	text = { "FFFFFF", "D6F4FF", "FFD6F4" },
	line = "2B1F66",
	size = 30,
	room = 124,
	drop = 2,
	paint = function(s)
		local function stone(x: number, y: number, long: number, wide: number, lean: number, low: string, high: string)
			local a = math.rad(lean)
			local function at(px: number, py: number): Vector2
				return V2(x + px * cos(a) + py * sin(a), y + px * sin(a) - py * cos(a))
			end
			local l, r, tip = at(-wide / 2, long * 0.68), at(wide / 2, long * 0.68), at(0, long)
			local bl, br = at(-wide * 0.34, 0), at(wide * 0.34, 0)
			local ml, mb = at(-wide * 0.1, long * 0.6), at(-wide * 0.08, 0)
			poly(
				s,
				{ bl, l, tip, r, br },
				{ fill = { high, low }, line = "2B1F66", wide = 2.6, glow = high, reach = 9 }
			)
			poly(s, { bl, l, ml, mb }, { fill = { "FFFFFF", high }, alpha = 0.62 })
			poly(s, { l, tip, ml }, { fill = { "FFFFFF" }, alpha = 0.8 })
			poly(s, { ml, tip, r }, { fill = { "FFFFFF", high }, alpha = 0.35 })
			stroke(s, { mb, ml, tip }, 1, 1, { fill = { "FFFFFF" }, alpha = 0.8 })
		end
		for side = -1, 1, 2 do
			stone(side * 66, 26, 62, 24, side * 88, "5A6BFF", "9CE8FF")
			stone(side * 70, 20, 78, 28, side * 66, "8A5CF5", "D9B8FF")
			stone(side * 60, 14, 80, 28, side * 42, "E05AC0", "FFB8EC")
			stone(side * 46, 6, 66, 24, side * 20, "3FA0F5", "A8F0FF")
			stone(side * 78, 34, 44, 17, side * 112, "E05AC0", "FFC8F0")
		end
		stone(0, 0, 66, 28, 0, "7C5CFF", "C8F4FF")
		local slab = { V2(-92, 4), V2(-74, -22), V2(74, -22), V2(92, 4), V2(74, 32), V2(-74, 32) }
		poly(s, slab, {
			fill = { "7CD8FF", "7C8BFF", "B56BFF", "FF7FD6" },
			angle = 78,
			line = "2B1F66",
			wide = 3.4,
			bevel = 5,
			glow = "BDF3FF",
			reach = 10,
		})
		poly(s, { V2(-92, 4), V2(-74, -22), V2(-40, -22), V2(-62, 4) }, { fill = { "FFFFFF", "BDF3FF" }, alpha = 0.55 })
		poly(s, { V2(-22, -22), V2(12, -22), V2(-26, 32), V2(-52, 32) }, { fill = { "FFFFFF" }, alpha = 0.2 })
		poly(s, { V2(74, -22), V2(92, 4), V2(74, 32), V2(60, 4) }, { fill = { "FFFFFF", "FFB8EC" }, alpha = 0.38 })
		poly(s, { V2(28, -22), V2(40, -22), V2(6, 32), V2(-4, 32) }, { fill = { "FFFFFF" }, alpha = 0.28 })
		sparkle(s, -84, -28, 26, "BDF3FF")
		sparkle(s, 98, -34, 20, "FFC8F0")
		sparkle(s, 64, 40, 18, "FFFFFF")
		sparkle(s, 5, -57, 20, "FFFFFF")
		sparkle(s, -128, 34, 14, "FFC8F0")
	end,
}

-- A heart pierced by a pencil, behind a satin ribbon.
all.heartTitle = {
	text = { "FFFFFF", "FFE6F0" },
	line = "7D0F3C",
	size = 25,
	room = 196,
	drop = 8,
	paint = function(s)
		for i, h in ipairs({
			{ -134, -26, 26 },
			{ 138, -30, 22 },
			{ -98, -48, 15 },
			{ 98, -52, 14 },
			{ 152, 4, 13 },
			{ -154, 6, 12 },
		}) do
			poly(s, heart(h[1], h[2], h[3]), {
				fill = { if i % 2 == 0 then "FFC2DA" else "FF9ABF", "FF4D8A" },
				line = "7D0F3C",
				wide = 2,
				bevel = 3,
				glow = "FFB8D4",
				reach = 6,
			})
		end
		poly(s, heart(0, -3, 116), {
			fill = { "FF9ABF", "FF3D7F", "C2185B" },
			line = "7D0F3C",
			wide = 3.6,
			bevel = 11,
			glow = "FF7FB0",
			reach = 14,
		})
		stroke(s, bend({ V2(-41, -22), V2(-34, -38), V2(-20, -43) }, 5), 5, 7, { fill = { "FFFFFF" }, alpha = 0.75 })
		-- The pencil enters low on the left and leaves high on the right.
		local dir = V2(cos(math.rad(-27)), sin(math.rad(-27)))
		local out = V2(-dir.Y, dir.X)
		local function at(along: number, across: number): Vector2
			return dir * along + out * across + V2(0, -8)
		end
		poly(
			s,
			{ at(40, -8), at(96, -8), at(96, 8), at(40, 8) },
			{ fill = { "FFE27A", "FFB52E" }, line = "5A2E0A", wide = 2.4 }
		)
		poly(s, { at(40, -3), at(96, -3), at(96, 3), at(40, 3) }, { fill = { "FFF3B8" }, alpha = 0.8 })
		poly(s, { at(96, -8), at(114, 0), at(96, 8) }, { fill = { "FFE8C8", "F0C48A" }, line = "5A2E0A", wide = 2.4 })
		poly(s, { at(107, -3), at(114, 0), at(107, 3) }, { fill = { "3A2A4A" } })
		poly(
			s,
			{ at(-66, -8), at(-98, -8), at(-98, 8), at(-66, 8) },
			{ fill = { "FFE27A", "FFB52E" }, line = "5A2E0A", wide = 2.4 }
		)
		poly(
			s,
			{ at(-98, -9), at(-106, -9), at(-106, 9), at(-98, 9) },
			{ fill = { "FFFFFF", "A9B4CC" }, line = "5A2E0A", wide = 2.2 }
		)
		poly(
			s,
			{ at(-106, -8), at(-117, -7), at(-117, 7), at(-106, 8) },
			{ fill = { "FFB8CC", "FF7FA0" }, line = "5A2E0A", wide = 2.2 },
			1
		)
		-- Ribbon tails, folds and the band.
		both({ V2(92, 6), V2(150, 12), V2(138, 28), V2(152, 46), V2(92, 40) }, function(tail)
			poly(s, tail, { fill = { "E0316F", "A8144C" }, line = "7D0F3C", wide = 2.8, bevel = 4 })
		end)
		both({ V2(92, 40), V2(112, 40), V2(92, 28) }, function(fold)
			poly(s, fold, { fill = { "6B0A34" }, line = "7D0F3C", wide = 2 })
		end)
		local band = {}
		for i = 0, 12 do
			local x = -112 + i * 18.67
			band[i + 1] = V2(x, -12 + (x / 112) ^ 2 * 5)
		end
		for i = 12, 0, -1 do
			local x = -112 + i * 18.67
			table.insert(band, V2(x, 30 + (x / 112) ^ 2 * 5))
		end
		poly(
			s,
			band,
			{ fill = { "FF8FBA", "FF4D8C", "E0316F" }, line = "7D0F3C", wide = 3.2, bevel = 5, gloss = 0.18 },
			1
		)
		for i = 0, 28 do
			local x = -104 + i * 7.4
			local dip = (x / 112) ^ 2 * 5
			box(s, x, -7 + dip, 4, 1.5, 0.7, { fill = { "FFE3EE" }, alpha = 0.85 })
			box(s, x, 25 + dip, 4, 1.5, 0.7, { fill = { "FFE3EE" }, alpha = 0.85 })
		end
		sparkle(s, 60, -44, 18, "FFFFFF")
		sparkle(s, -70, 44, 14, "FFFFFF")
	end,
}

-- Four jigsaw pieces that lock together under one crown.
all.squadTitle = {
	text = { "FFFFFF", "FFFFFF" },
	line = "2B2845",
	size = 27,
	room = 190,
	drop = 8,
	paint = function(s)
		for i = 0, 17 do
			local x, y = sin(i * 5.1) * 158, -44 + i % 5 * 9 + (if i % 2 == 0 then 0 else 52)
			local tone = ({ "FF5A6E", "FFC83D", "3FD28F", "3FA8FF", "B06BFF" })[i % 5 + 1]
			if math.abs(x) > 40 then
				box(s, x, y, 8, 5, 1.4, { fill = { tone }, line = "2B2845", wide = 1.3 }, sin(i) * 0.9)
			end
		end
		local pieces = {
			{ "FF9AA6", "FF4D66", "C9283F" },
			{ "FFE99A", "FFC02E", "D9871A" },
			{ "9CF2C4", "33CC85", "168F5A" },
			{ "9CD6FF", "3A9CFF", "1F5FD0" },
		}
		local w, top, low = 58, -18, 36
		-- Tabs point right, or down and up, so neighbours really interlock.
		local function piece(i: number): { Vector2 }
			local x = -w * 2 + (i - 1) * w
			local lift = if i % 2 == 0 then -3 else 3
			local t, b = top + lift, low + lift
			local shape = { V2(x, t), V2(x + w * 0.36, t) }
			if i % 2 == 0 then
				for k = 0, 8 do
					local a = math.rad(-145 + k * 290 / 8)
					table.insert(shape, V2(x + w * 0.5 + sin(a) * 9, t - 7 - cos(a) * 9))
				end
			end
			table.insert(shape, V2(x + w * 0.64, t))
			table.insert(shape, V2(x + w, t))
			if i < 4 then
				table.insert(shape, V2(x + w, 1))
				for k = 0, 8 do
					local a = math.rad(-145 + k * 290 / 8)
					table.insert(shape, V2(x + w + 7 + cos(a) * 9, 9 + sin(a) * 9))
				end
				table.insert(shape, V2(x + w, 17))
			end
			table.insert(shape, V2(x + w, b))
			table.insert(shape, V2(x, b))
			return shape
		end
		for i = 4, 1, -1 do
			local shape = piece(i)
			local under = {}
			for k, p in ipairs(shape) do
				under[k] = p + V2(0, 6)
			end
			poly(s, under, { fill = { pieces[i][3] }, line = "2B2845", wide = 3.2 }, 1.5)
		end
		for i = 4, 1, -1 do
			poly(s, piece(i), { fill = { pieces[i][1], pieces[i][2] }, line = "2B2845", wide = 2.4, bevel = 5 }, 1.5)
		end
		for i, x in ipairs({ -87, -29, 29, 87 }) do
			-- A small face for each friend.
			local y = if i % 2 == 0 then 27 else 33
			for side = -1, 1, 2 do
				oval(s, x + side * 6, y - 1, 3.4, 4.6, { fill = { "2B2845" } })
			end
			stroke(s, { V2(x - 3, y + 2), V2(x, y + 4), V2(x + 3, y + 2) }, 1.7, 1.7, { fill = { "2B2845" } })
		end
		crown(s, 0, -42, 52)
		sparkle(s, -122, -30, 20, "FFFFFF")
		sparkle(s, 124, -28, 24, "FFFFFF")
	end,
}

-- The top title: golden wings, rays, laurel, a crown and a plate that is half gold and half rainbow.
all.legendTitle = {
	text = { "FFFFFF", "FFF6C4", "FFD75E" },
	line = "4A1F06",
	size = 30,
	room = 166,
	drop = 6,
	paint = function(s)
		for i = 0, 17 do
			local a = i / 18 * pi * 2 + 0.17
			local far = if i % 2 == 0 then 1 else 0.8
			local tip = V2(cos(a) * 160 * far, 2 + sin(a) * 64 * far)
			local side = V2(-sin(a), cos(a) * 0.6) * 9
			poly(
				s,
				{ V2(side.X, side.Y), tip, V2(-side.X, -side.Y) },
				{ fill = { "FFF6C4" }, alpha = 0.34, glow = "FFE27A", reach = 5 }
			)
		end
		Stencil.haze(s, 0, 0, 320, 140, "FFE27A", 0.8)
		-- Three rows of feathers on each side.
		for side = -1, 1, 2 do
			local rows = {
				{ n = 6, long = 78, wide = 15, y = 12, tones = { "FFF6C4", "FFC02E", "C96F12" } },
				{ n = 5, long = 52, wide = 13, y = 14, tones = { "FFFFFF", "FFE07A", "E8961A" } },
				{ n = 4, long = 30, wide = 11, y = 15, tones = { "FFFFFF", "FFF3C0", "FFC845" } },
			}
			for _, row in ipairs(rows) do
				for i = row.n - 1, 0, -1 do
					local a = math.rad(-58 + i * (76 / (row.n - 1)))
					local long = row.long * (1 - i * 0.075)
					local dir, out = V2(cos(a), sin(a)), V2(-sin(a), cos(a))
					local root = V2(78, row.y - 4 + i * 3)
					local quill = {}
					for _, p in ipairs({
						{ 0, -0.24 },
						{ 0.35, -0.5 },
						{ 0.75, -0.46 },
						{ 1, -0.02 },
						{ 0.8, 0.4 },
						{ 0.4, 0.5 },
						{ 0, 0.26 },
					}) do
						local spot = root
							+ dir * (p[1] * long)
							+ out * (p[2] * row.wide)
							+ V2(0, -(p[1] ^ 2) * long * 0.1)
						table.insert(quill, V2(spot.X * side, spot.Y))
					end
					poly(s, bend(quill, 3, true), { fill = row.tones, line = "6B3208", wide = 1.9, bevel = 3.4 })
				end
			end
		end
		-- Plate: rim, gold half, rainbow half.
		local function shield(grow: number): { Vector2 }
			return bend({
				V2(-98 - grow, 4),
				V2(-86 - grow, -18 - grow),
				V2(-40, -19 - grow),
				V2(0, -26 - grow),
				V2(40, -19 - grow),
				V2(86 + grow, -18 - grow),
				V2(98 + grow, 4),
				V2(86 + grow, 28 + grow),
				V2(40, 31 + grow),
				V2(0, 40 + grow),
				V2(-40, 31 + grow),
				V2(-86 - grow, 28 + grow),
			}, 5, true)
		end
		poly(s, shield(5), { fill = { "FFF6C4", "FFC83D", "B8640E" }, line = "4A1F06", wide = 3, bevel = 4 })
		local plate = shield(-1)
		poly(s, plate, {
			fill = { "FF4D66", "FF9A2E", "FFD93D", "3FD28F", "3FA8FF", "8A5CFF" },
			angle = 90,
			line = "4A1F06",
			wide = 1.6,
			bevel = 5,
		})
		-- The gold half ends in a brush-torn edge.
		local gold = {}
		for _, p in ipairs(plate) do
			if p.X < -9 then
				table.insert(gold, p)
			end
		end
		-- The outline starts at the far left, so its two halves meet again there.
		local upper, lower = {}, {}
		for _, p in ipairs(gold) do
			table.insert(if p.Y < 4 then upper else lower, p)
		end
		table.sort(upper, function(a, b)
			return a.X < b.X
		end)
		table.sort(lower, function(a, b)
			return a.X > b.X
		end)
		local torn = table.clone(upper)
		for i = 0, 9 do
			table.insert(torn, V2(-6 + (if i % 2 == 0 then 7 else -5) + sin(i * 2) * 3, -22 + i * 6.4))
		end
		for _, p in ipairs(lower) do
			table.insert(torn, p)
		end
		poly(s, torn, { fill = { "FFF0A8", "FFC22E", "D9801A" }, bevel = 5 })
		stroke(
			s,
			bend({ V2(-84, -9), V2(-40, -13), V2(0, -19), V2(40, -13), V2(84, -9) }, 5),
			3,
			3,
			{ fill = { "FFFFFF" }, alpha = 0.55 }
		)
		-- Laurel and a ruby at the foot.
		for side = -1, 1, 2 do
			for i = 0, 4 do
				local x, y = side * (16 + i * 11), 48 - i * i * 0.55
				oval(
					s,
					x,
					y - 4,
					13,
					6.4,
					{ fill = { "FFF3B0", "E8A01F" }, line = "4A1F06", wide = 1.5, bevel = 2 },
					side * -(34 + i * 6)
				)
				oval(
					s,
					x + side * 2,
					y + 4,
					12,
					6,
					{ fill = { "FFE27A", "D98A1F" }, line = "4A1F06", wide = 1.5, bevel = 2 },
					side * (24 - i * 5)
				)
			end
		end
		poly(s, { V2(0, 31), V2(12, 41), V2(0, 58), V2(-12, 41) }, {
			fill = { "FFB8C8", "FF3D66", "B0123C" },
			line = "4A1F06",
			wide = 2.6,
			bevel = 5,
			glow = "FF7F9A",
			reach = 7,
		})
		poly(s, { V2(0, 34), V2(6, 41), V2(0, 45), V2(-6, 41) }, { fill = { "FFFFFF" }, alpha = 0.55 })
		crown(s, 0, -42, 58)
		sparkle(s, -108, -44, 26, "FFF6C4")
		sparkle(s, 112, -46, 30, "FFFFFF")
		sparkle(s, 62, -34, 16, "FFFFFF")
		sparkle(s, -150, 26, 16, "FFE27A")
		sparkle(s, 148, 30, 18, "FFE27A")
	end,
}

-- Permanent board designs. Each uses the same badge silhouette with its own
-- stone, feathers and centrepiece so the two leaderboards read differently.
local function podium(weekly: boolean): Crest
	local edge = if weekly then "591633" else "18244D"
	local stone = if weekly then { "FFBC7D", "ED3863", "7A1451" } else { "60F5FF", "2675E2", "3C208A" }
	local gold = { "FFFBD9", "FFCE48", "BD6417" }
	return {
		text = if weekly then { "FFFFFF", "FFF8B0", "FFD168" } else { "FFFFFF", "C4FCFF", "75E7FF" },
		line = edge,
		size = 29,
		room = 191,
		drop = 3,
		paint = function(s)
			for side = -1, 1, 2 do
				for i = 0, 4 do
					local tip = 159 - i * 8
					local lift = -59 + i * 26
					poly(
						s,
						bend({
							V2(side * 70, -12),
							V2(side * (tip - 26), lift * 0.63),
							V2(side * tip, lift),
							V2(side * (tip - 6), lift + 19),
							V2(side * 91, 23),
						}, 3, true),
						{ fill = if i % 2 == 0 then gold else stone, line = edge, wide = 2.5, bevel = 5 }
					)
				end
				for i = 0, 4 do
					local x, y = side * (24 + i * 16), 49 - i * i * 0.85
					oval(s, x, y, 13, 6, { fill = gold, line = edge, wide = 2, bevel = 3 }, -side * (20 + 6 * i))
				end
				sparkle(s, side * 122, -46, 20, "FFF6B4")
				sparkle(s, side * 147, 26, 17, "FFFFFF")
			end
			box(s, 0, 3, 228, 68, 28, { fill = gold, line = edge, wide = 3.5, bevel = 6 })
			box(s, 0, 3, 212, 54, 22, { fill = stone, line = edge, wide = 2, bevel = 6, gloss = 0.25 })
			for side = -1, 1, 2 do
				poly(s, star(side * 109, 3, 4, 23, 0.49), { fill = gold, line = edge, wide = 2, bevel = 3 })
				sparkle(s, side * 109, 0, 13, "FFFFD9")
			end
			poly(s, { V2(0, 32), V2(18, 44), V2(0, 67), V2(-18, 44) }, {
				fill = stone,
				line = "FFC843",
				wide = 4,
				bevel = 6,
				glow = stone[2],
				reach = 8,
			})
			sparkle(s, -4, 43, 12, "FFFFFF")
			if weekly then
				crown(s, 0, -43, 68)
			else
				poly(
					s,
					star(0, -42, 5, 53, 0.55),
					{ fill = gold, line = edge, wide = 3, bevel = 6, glow = "FFD36C", reach = 9 }
				)
				sparkle(s, 0, -43, 22, "FFFFFF")
			end
		end,
	}
end

all.champion = podium(true)
all.hallTitle = podium(false)

for _, more in ipairs({ funny, kids } :: { any }) do
	for id, crest in pairs(more({ stencil = Stencil, sparkle = sparkle, both = both })) do
		all[id] = crest
	end
end

Crests.all = table.freeze(all)
return Crests
