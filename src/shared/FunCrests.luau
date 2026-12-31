--!strict
-- Crests for the funny titles. Crests hands over its brushes and adds these to its own list.
type Kit = { stencil: any, sparkle: (any, number, number, number, string) -> (), both: any }

local V2 = Vector2.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local ink = "2B2140"

return function(kit: Kit): { [string]: any }
	local S = kit.stencil
	local poly, box, oval, stroke, star, bend = S.poly, S.box, S.oval, S.stroke, S.star, S.bend
	local sparkle, both = kit.sparkle, kit.both
	local all: { [string]: any } = {}

	-- Two round eyes. `look` moves the pupils sideways and down.
	local function eyes(s: any, x: number, y: number, gap: number, wide: number, look: Vector2, line: string)
		for side = -1, 1, 2 do
			oval(s, x + side * gap, y, wide, wide * 1.12, { fill = { "FFFFFF", "E4EAFB" }, line = line, wide = 2 })
			oval(s, x + side * gap + look.X, y + look.Y, wide * 0.5, wide * 0.6, { fill = { ink } })
			oval(
				s,
				x + side * gap + look.X + wide * 0.11,
				y + look.Y - wide * 0.15,
				wide * 0.17,
				wide * 0.18,
				{ fill = { "FFFFFF" } }
			)
		end
	end

	-- A brush from `from` towards `to`, with a loaded tip.
	local function brush(s: any, from: Vector2, to: Vector2, wide: number, wood: { string }, paint: { string })
		local way = (to - from).Unit
		local out = V2(-way.Y, way.X)
		local long = (to - from).Magnitude
		local function at(a: number, b: number): Vector2
			return from + way * (a * long) + out * (b * wide)
		end
		stroke(s, { at(0, 0), at(0.66, 0) }, wide * 0.5, wide * 0.8, { fill = wood, line = ink, wide = 2 })
		poly(
			s,
			{ at(0.6, -0.5), at(0.74, -0.58), at(0.74, 0.58), at(0.6, 0.5) },
			{ fill = { "FFF6C4", "FFC83D", "C9821A" }, line = ink, wide = 2 }
		)
		poly(
			s,
			bend({
				at(0.74, -0.5),
				at(0.84, -0.78),
				at(0.94, -0.36),
				at(1.06, 0),
				at(0.94, 0.4),
				at(0.84, 0.78),
				at(0.74, 0.5),
			}, 4, true),
			{ fill = paint, line = ink, wide = 2, bevel = 3, glow = paint[1], reach = 6 }
		)
	end

	-- A gold frame around a very serious portrait of a stick figure's name.
	all.stickTitle = {
		text = { "FFFFFF", "FFF0B8", "FFD23F" },
		line = "3A1D4A",
		size = 26,
		room = 176,
		drop = 6,
		paint = function(s)
			S.haze(s, 0, 4, 330, 130, "FFE27A", 0.7)
			-- Frame, mat and a blackboard.
			box(s, 0, 12, 226, 68, 11, { fill = { "7A3F0E" }, line = "4A2408", wide = 3 })
			box(s, 0, 7, 226, 68, 11, {
				fill = { "FFF6C4", "FFC83D", "D98A1F" },
				line = "4A2408",
				wide = 3,
				bevel = 6,
				glow = "FFE27A",
				reach = 9,
			})
			box(s, 0, 7, 202, 47, 6, { fill = { "2F6B5A", "1C4A42" }, line = "7A3F0E", wide = 2.4 })
			for i = 0, 10 do
				local x = -92 + i * 18.4
				stroke(
					s,
					{ V2(x, -11), V2(x + 7, -13 + i % 3), V2(x + 12, -10) },
					1.5,
					1,
					{ fill = { "FFFFFF" }, alpha = 0.3 }
				)
			end
			for _, spot in ipairs({ V2(-105, -20), V2(105, -20), V2(-105, 34), V2(105, 34) }) do
				poly(
					s,
					star(spot.X, spot.Y, 4, 20, 0.55, 45),
					{ fill = { "FFFFFF", "FFD75E", "D98A1F" }, line = "4A2408", wide = 2, bevel = 3 },
					1
				)
			end
			-- A stick figure is painted twice: a fat white sticker edge, then ink.
			local function figure(x: number, y: number, lines: { { Vector2 } }, head: Vector2, tone: string)
				for pass = 1, 2 do
					local look = if pass == 1
						then { fill = { "FFFFFF" }, line = ink, wide = 1.4 }
						else { fill = { ink } }
					local wide = if pass == 1 then 11 else 5
					for _, path in ipairs(lines) do
						local moved = {}
						for i, p in ipairs(path) do
							moved[i] = p + V2(x, y)
						end
						stroke(s, moved, wide, wide, look)
					end
					if pass == 1 then
						oval(s, x + head.X, y + head.Y, 32, 32, { fill = { "FFFFFF" }, line = ink, wide = 1.4 })
					end
				end
				oval(s, x + head.X, y + head.Y, 24, 24, { fill = { "FFFFFF", tone }, line = ink, wide = 4 })
				for side = -1, 1, 2 do
					oval(s, x + head.X + side * 4.4, y + head.Y - 1, 3.4, 5, { fill = { ink } })
				end
				stroke(
					s,
					{ head + V2(x - 4, y + 4), head + V2(x, y + 6.5), head + V2(x + 4, y + 4) },
					1.8,
					1.8,
					{ fill = { ink } }
				)
			end
			-- The one on the left holds up a trophy, the one on the right bows to nobody.
			figure(-138, 8, {
				{ V2(0, -6), V2(0, 24) },
				{ V2(0, 24), V2(-11, 46) },
				{ V2(0, 24), V2(11, 46) },
				{ V2(0, 6), V2(-21, -4), V2(-15, -34) },
				{ V2(0, 6), V2(21, -4), V2(15, -34) },
			}, V2(0, -16), "FFE27A")
			poly(
				s,
				bend(
					{ V2(-154, -62), V2(-122, -62), V2(-125, -46), V2(-134, -38), V2(-142, -38), V2(-151, -46) },
					3,
					true
				),
				{
					fill = { "FFFBD6", "FFC83D", "D98A1F" },
					line = "4A2408",
					wide = 2.4,
					bevel = 4,
					glow = "FFE27A",
					reach = 8,
				}
			)
			box(s, -138, -31, 22, 7, 2, { fill = { "FFE58A", "C9781A" }, line = "4A2408", wide = 2 })
			poly(s, star(-138, -52, 5, 12, 0.5), { fill = { "FFFFFF" } })
			figure(142, 8, {
				{ V2(-6, 0), V2(4, 24) },
				{ V2(4, 24), V2(-4, 46) },
				{ V2(4, 24), V2(14, 46) },
				{ V2(-4, 6), V2(-20, 14), V2(-14, 26) },
				{ V2(-4, 6), V2(12, 2), V2(20, 16) },
			}, V2(-12, -10), "9CE8FF")
			sparkle(s, -104, -46, 16, "FFE27A")
			sparkle(s, 112, -44, 22, "FFE27A")
			sparkle(s, 40, -40, 14, "FFFFFF")
		end,
	}

	-- Glasses, a moustache and a sign. Nobody will ever know.
	all.duckTitle = {
		text = { "FFFFFF", "FFF6C4" },
		line = "0E3A66",
		size = 27,
		room = 190,
		drop = 14,
		paint = function(s)
			for i, b in ipairs({
				{ -146, -30, 22 },
				{ -128, -50, 13 },
				{ 146, -34, 24 },
				{ 124, -54, 12 },
				{ -156, 2, 12 },
				{ 158, 0, 14 },
				{ 98, -44, 9 },
				{ -96, -42, 10 },
			}) do
				oval(
					s,
					b[1],
					b[2],
					b[3],
					b[3],
					{ fill = { "FFFFFF", "9CE0FF" }, alpha = 0.75, line = "FFFFFF", wide = 1.6 }
				)
				oval(
					s,
					b[1] - b[3] * 0.2,
					b[2] - b[3] * 0.2,
					b[3] * 0.24,
					b[3] * 0.2,
					{ fill = { "FFFFFF" }, alpha = 0.95 }
				)
				if i % 3 == 0 then
					sparkle(s, b[1] + 9, b[2] + 9, 11, "FFFFFF")
				end
			end
			-- Head with a tuft, then the bill.
			stroke(
				s,
				{ V2(-4, -62), V2(2, -72), V2(12, -73) },
				9,
				3,
				{ fill = { "FFE75A" }, line = "6B3208", wide = 2.4 }
			)
			oval(s, 0, -32, 92, 76, {
				fill = { "FFF08A", "FFD21F", "F5A31F" },
				line = "6B3208",
				wide = 3.2,
				bevel = 9,
				glow = "FFE27A",
				reach = 9,
			})
			oval(s, -34, -20, 14, 8, { fill = { "FF8A5A" }, alpha = 0.8 })
			oval(s, 34, -20, 14, 8, { fill = { "FF8A5A" }, alpha = 0.8 })
			poly(
				s,
				bend({
					V2(-40, -17),
					V2(-14, -29),
					V2(0, -31),
					V2(14, -29),
					V2(40, -17),
					V2(16, -11),
					V2(0, -8),
					V2(-16, -11),
				}, 4, true),
				{ fill = { "FFB347", "FF7A1F" }, line = "6B3208", wide = 2.4, bevel = 4 }
			)
			eyes(s, 0, -44, 17, 20, V2(4, 1), ink)
			for side = -1, 1, 2 do
				local rim = {}
				for i = 0, 24 do
					local a = i / 24 * pi * 2
					rim[i + 1] = V2(side * 17 + cos(a) * 14, -44 + sin(a) * 13.5)
				end
				stroke(s, rim, 3.6, 3.6, { fill = { ink } })
				stroke(s, { V2(side * 30, -46), V2(side * 43, -49) }, 3.4, 3, { fill = { ink } })
				-- Bushy brow and half a moustache.
				stroke(s, { V2(side * 7, -61), V2(side * 18, -65), V2(side * 29, -60) }, 6, 4, { fill = { "4A2A1A" } })
				stroke(
					s,
					bend({ V2(0, -25), V2(side * 12, -21), V2(side * 24, -24), V2(side * 32, -33) }, 4),
					11,
					2,
					{ fill = { "5A3420", "2B160C" }, line = "1E0C06", wide = 1 }
				)
			end
			stroke(s, { V2(-5, -46), V2(0, -48), V2(5, -46) }, 3.4, 3.4, { fill = { ink } })
			-- The sign, held by two wings.
			box(s, 0, 21, 228, 50, 14, { fill = { "0E4A80" }, line = "0E2A4A", wide = 3.2 })
			box(s, 0, 15, 228, 50, 14, {
				fill = { "7CD8FF", "2F9CF0", "1C6FD0" },
				line = "0E2A4A",
				wide = 3.2,
				bevel = 5,
				gloss = 0.24,
			})
			both({
				V2(100, -14),
				V2(116, -22),
				V2(134, -12),
				V2(150, 2),
				V2(146, 12),
				V2(152, 22),
				V2(140, 28),
				V2(138, 38),
				V2(120, 38),
				V2(104, 28),
				V2(110, 16),
				V2(98, 8),
			}, function(wing)
				poly(
					s,
					bend(wing, 4, true),
					{ fill = { "FFF08A", "FFD21F", "F5A31F" }, line = "6B3208", wide = 3, bevel = 6 }
				)
			end)
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(side * 116, 4), V2(side * 128, 9), V2(side * 136, 7) },
					2.4,
					1.6,
					{ fill = { "C9781A" } }
				)
				stroke(
					s,
					{ V2(side * 114, 18), V2(side * 125, 22), V2(side * 132, 20) },
					2.4,
					1.6,
					{ fill = { "C9781A" } }
				)
			end
		end,
	}

	-- One banana skin, one skid mark, one flying brush.
	all.bananaTitle = {
		text = { "FFFFFF", "FFF3C0" },
		line = "4A0F4F",
		size = 28,
		turn = -3,
		room = 180,
		drop = 4,
		paint = function(s)
			-- The smear carries the name.
			local smear = {}
			for i = 0, 20 do
				local x = -112 + i * 12
				table.insert(smear, V2(x, -24 - i * 0.4 + sin(i * 1.9) * 3.4))
			end
			for i = 0, 4 do
				table.insert(smear, V2(134 + (if i % 2 == 0 then 18 else -4), -26 + i * 13))
			end
			for i = 20, 0, -1 do
				local x = -112 + i * 12
				table.insert(smear, V2(x, 36 - i * 0.5 + cos(i * 2.3) * 3.6))
			end
			table.insert(smear, V2(-128, 24))
			table.insert(smear, V2(-122, 4))
			table.insert(smear, V2(-130, -12))
			local lower = {}
			for i, p in ipairs(smear) do
				lower[i] = p + V2(0, 5)
			end
			poly(s, lower, { fill = { "7A1248" }, line = "4A0F4F", wide = 3 }, 2)
			poly(s, smear, {
				fill = { "FFB01F", "FF5F7A", "D83FA8", "8A3FE0" },
				angle = 88,
				line = "4A0F4F",
				wide = 3,
				bevel = 6,
				glow = "FF8AC0",
				reach = 8,
			}, 2)
			for i = 0, 5 do
				local y = -14 + i * 8.6
				stroke(
					s,
					{ V2(-96 + i * 5, y), V2(-20, y - 2), V2(60, y - 1), V2(118 - i * 6, y - 4) },
					2.6,
					1,
					{ fill = { "FFFFFF" }, alpha = 0.24 }
				)
			end
			for i, d in ipairs({
				{ 70, -46, 13 },
				{ 96, -38, 8 },
				{ 38, -42, 8 },
				{ 86, 46, 10 },
				{ 112, 42, 7 },
				{ -60, 50, 8 },
				{ 18, 48, 6 },
			}) do
				oval(s, d[1], d[2], d[3] * 1.15, d[3], {
					fill = { "FFE3F2", ({ "FF5F7A", "FFB01F", "8A3FE0" })[i % 3 + 1] },
					line = "4A0F4F",
					wide = 2,
				}, i * 40)
			end
			-- The skin: three flaps and a stub.
			local peel = { fill = { "FFF6A8", "FFD92E", "E8A31F" }, line = "5A3A08", wide = 2.8, bevel = 5 }
			for _, flap in ipairs({
				{ V2(-128, -26), V2(-150, -20), V2(-164, 0), V2(-164, 22), V2(-152, 12), V2(-138, 0), V2(-124, -8) },
				{ V2(-116, -26), V2(-98, -16), V2(-90, 4), V2(-92, 26), V2(-103, 14), V2(-114, 2), V2(-126, -8) },
				{ V2(-130, -20), V2(-136, 4), V2(-132, 30), V2(-120, 44), V2(-116, 24), V2(-114, 2), V2(-116, -20) },
			}) do
				poly(s, bend(flap, 4, true), peel)
			end
			poly(
				s,
				bend(
					{ V2(-132, -16), V2(-134, -38), V2(-130, -56), V2(-118, -56), V2(-113, -38), V2(-113, -16) },
					3,
					true
				),
				peel
			)
			box(s, -124, -59, 13, 9, 2, { fill = { "7A5A1E", "4A3008" }, line = "3A2408", wide = 2 })
			eyes(s, -123, -31, 5.4, 9, V2(1, 1), "5A3A08")
			stroke(s, { V2(-128, -20), V2(-123, -17), V2(-118, -20) }, 2, 2, { fill = { "5A3A08" } })
			brush(s, V2(98, 22), V2(156, -46), 15, { "7CC4FF", "2F6BE0" }, { "FF8AC0", "E02F7A" })
			-- Motion marks and a dizzy star.
			for i = 0, 2 do
				stroke(
					s,
					{ V2(-156 + i * 7, 44 + i * 6), V2(-136 + i * 8, 48 + i * 6) },
					3,
					1.4,
					{ fill = { "FFFFFF" }, line = "4A0F4F", wide = 1 }
				)
			end
			poly(s, star(-92, -46, 5, 20, 0.5, 14), {
				fill = { "FFFFFF", "FFE27A" },
				line = "5A3A08",
				wide = 2,
				bevel = 3,
				glow = "FFE27A",
				reach = 7,
			}, 1)
			sparkle(s, 134, 34, 18, "FFFFFF")
		end,
	}

	-- It has ears. It has five legs. It is a cat.
	all.potatoTitle = {
		text = { "FFFFFF", "FFF0D6" },
		line = "4A2208",
		size = 26,
		room = 180,
		drop = 6,
		paint = function(s)
			-- Paper with a big red grade.
			local page = {}
			for i = 0, 12 do
				table.insert(page, V2(-150 + i * 25, -58 + i % 2 * 2))
			end
			for i = 12, 0, -1 do
				table.insert(page, V2(-150 + i * 25, 62 + i % 2 * 3))
			end
			poly(s, page, { fill = { "FFFFFF", "EAF3FF" }, line = "3A4A7A", wide = 2.6 }, 4)
			for i = 0, 9 do
				stroke(
					s,
					{ V2(-146, -46 + i * 11.5), V2(148, -46 + i * 11.5) },
					1.1,
					1.1,
					{ fill = { "9CC4F5" }, alpha = 0.7 }
				)
			end
			-- Legs, one of them extra.
			for i, x in ipairs({ -78, -44, -4, 44, 80 }) do
				stroke(
					s,
					{ V2(x, 32), V2(x + sin(i * 3) * 4, 46), V2(x + 2, 58), V2(x - 9, 60) },
					8,
					7,
					{ fill = { "E8934A" }, line = "4A2208", wide = 2.6 }
				)
			end
			-- Tail.
			stroke(
				s,
				bend({ V2(96, 14), V2(126, 22), V2(142, 2), V2(128, -20), V2(140, -44) }, 6),
				15,
				9,
				{ fill = { "FFC07A", "E8934A" }, line = "4A2208", wide = 3 }
			)
			for i, spot in ipairs({ V2(124, 20), V2(140, 0), V2(130, -20) }) do
				stroke(s, { spot + V2(-5, -3 + i), spot + V2(5, 3 - i) }, 3.4, 3.4, { fill = { "9A4F1A" } })
			end
			local potato = bend({
				V2(-104, -22),
				V2(-62, -30),
				V2(-16, -25),
				V2(34, -30),
				V2(84, -22),
				V2(110, 2),
				V2(100, 30),
				V2(52, 39),
				V2(4, 36),
				V2(-52, 41),
				V2(-102, 32),
				V2(-116, 6),
			}, 5, true)
			poly(s, potato, {
				fill = { "FFD9A0", "F5A85A", "D9783A" },
				line = "4A2208",
				wide = 3.4,
				bevel = 8,
				glow = "FFC07A",
				reach = 6,
			})
			for i = 0, 3 do
				local x = 40 + i * 17
				stroke(s, { V2(x, -27 + i * 1.4), V2(x + 3, -18), V2(x - 1, -13) }, 5, 2, { fill = { "B8622A" } })
			end
			-- The head is a second potato, with two very different ears.
			poly(
				s,
				{ V2(-146, -22), V2(-150, -60), V2(-122, -42) },
				{ fill = { "FFC07A", "E8934A" }, line = "4A2208", wide = 3, bevel = 4 },
				2
			)
			poly(
				s,
				{ V2(-112, -42), V2(-90, -52), V2(-92, -26) },
				{ fill = { "FFC07A", "E8934A" }, line = "4A2208", wide = 3, bevel = 3 },
				2
			)
			oval(
				s,
				-118,
				-16,
				66,
				54,
				{ fill = { "FFE3B8", "FFB86A", "E8863A" }, line = "4A2208", wide = 3.2, bevel = 7 },
				8
			)
			oval(s, -132, -22, 19, 21, { fill = { "FFFFFF" }, line = "4A2208", wide = 2.2 })
			oval(s, -106, -19, 12, 14, { fill = { "FFFFFF" }, line = "4A2208", wide = 2.2 })
			oval(s, -129, -19, 7, 8, { fill = { ink } })
			oval(s, -108, -20, 5, 6, { fill = { ink } })
			poly(
				s,
				{ V2(-123, -11), V2(-115, -11), V2(-119, -6) },
				{ fill = { "FF6A8F" }, line = "4A2208", wide = 1.4 },
				1
			)
			stroke(
				s,
				{ V2(-128, -5), V2(-123, -1), V2(-119, -5), V2(-114, -1), V2(-109, -5) },
				2.2,
				2.2,
				{ fill = { "4A2208" } }
			)
			for i = -1, 1 do
				stroke(s, { V2(-138, -9 + i * 3), V2(-160, -11 + i * 8) }, 2, 1.4, { fill = { "4A2208" } })
				stroke(s, { V2(-100, -8 + i * 3), V2(-80, -9 + i * 7) }, 2, 1.4, { fill = { "4A2208" } })
			end
			-- Teacher's stamp.
			stroke(
				s,
				bend({ V2(76, -46), V2(94, -58), V2(112, -48), V2(104, -34), V2(84, -34), V2(75, -45) }, 5),
				3.4,
				2.6,
				{ fill = { "F02F4F" } }
			)
			stroke(s, { V2(88, -46), V2(93, -41), V2(102, -52) }, 3.4, 2.6, { fill = { "F02F4F" } })
		end,
	}

	-- The alarm goes off, and so does everything else.
	all.clockTitle = {
		text = { "FFFFFF", "FFF08A", "FFB52E" },
		line = "5A0A24",
		size = 25,
		room = 188,
		drop = 14,
		paint = function(s)
			local function blast(wide: number, tall: number, shift: number): { Vector2 }
				local points = {}
				for i = 0, 35 do
					local a = i / 36 * pi * 2 + shift
					local r = if i % 2 == 0 then 1 - (i * 7 % 5) * 0.05 else 0.76
					points[i + 1] = V2(cos(a) * wide * r, 2 + sin(a) * tall * r)
				end
				return points
			end
			poly(s, blast(164, 72, 0), {
				fill = { "FF7A3D", "E02F45", "9A1238" },
				line = "5A0A24",
				wide = 3,
				bevel = 4,
				glow = "FF7A3D",
				reach = 9,
			})
			poly(s, blast(144, 60, 0.09), { fill = { "FFE75A", "FFB01F", "FF7A1F" }, line = "9A1238", wide = 2 })
			poly(s, blast(112, 48, 0.03), { fill = { "FFFFFF", "FFF6A8" } })
			-- Bells, hammer and feet.
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(side * 26, 8), V2(side * 38, 16) },
					9,
					7,
					{ fill = { "FFC83D" }, line = "5A0A24", wide = 2.6 }
				)
				poly(
					s,
					bend({
						V2(side * 12, -61),
						V2(side * 24, -72),
						V2(side * 40, -66),
						V2(side * 44, -50),
						V2(side * 33, -46),
					}, 4, true),
					{ fill = { "FFFBD6", "FFC83D", "D98A1F" }, line = "5A0A24", wide = 2.8, bevel = 5 }
				)
				for i = 0, 2 do
					local a = rad(-62 + i * 24)
					local from = V2(side * (28 + cos(a) * 26), -50 + sin(a) * 20)
					local to = V2(side * (28 + cos(a) * 37), -50 + sin(a) * 25)
					stroke(s, { from, to }, 3.4, 1.6, { fill = { "FFFFFF" }, line = "5A0A24", wide = 1.2 })
				end
			end
			stroke(s, { V2(0, -56), V2(0, -68) }, 6, 6, { fill = { "FFC83D" }, line = "5A0A24", wide = 2.4 })
			oval(s, 0, -70, 14, 10, { fill = { "FFF6C4", "FFC83D" }, line = "5A0A24", wide = 2.4 })
			oval(s, 0, -24, 82, 76, {
				fill = { "FF9A9A", "F0304A", "A8143A" },
				line = "5A0A24",
				wide = 3.2,
				bevel = 7,
			})
			oval(s, 0, -24, 60, 56, { fill = { "FFFFFF", "FFF3D6" }, line = "5A0A24", wide = 2.2 })
			for i = 0, 11 do
				local a = i / 12 * pi * 2
				local r = 24
				oval(s, sin(a) * r * 1.04, -24 - cos(a) * r * 0.97, 3, 3, { fill = { "A8143A" } })
			end
			-- A panicking face. The hand is one tick away from the top.
			eyes(s, 0, -30, 9, 14, V2(-1, -2), "5A0A24")
			oval(s, 0, -13, 13, 11, { fill = { "7A0F33" }, line = "5A0A24", wide = 1.6 })
			oval(s, 0, -10, 8, 4, { fill = { "FF7A8A" } })
			stroke(s, { V2(0, -24), V2(-11, -45) }, 3.6, 2.4, { fill = { "F0304A" } })
			-- Sweat.
			for side = -1, 1, 2 do
				poly(
					s,
					bend({ V2(side * 50, -40), V2(side * 57, -28), V2(side * 52, -21), V2(side * 46, -27) }, 4, true),
					{ fill = { "E3F8FF", "4FB8FF" }, line = "1C3A7A", wide = 1.8 }
				)
			end
			-- Name plate with hazard stripes.
			box(s, 0, 24, 222, 46, 10, { fill = { "7A0F33" }, line = "3A0618", wide = 3 })
			box(
				s,
				0,
				18,
				222,
				46,
				10,
				{ fill = { "FF7A5A", "E02F45", "A8143A" }, line = "3A0618", wide = 3, bevel = 5, gloss = 0.2 }
			)
			for side = -1, 1, 2 do
				for i = 0, 1 do
					local x = side * (106 - i * 9)
					poly(
						s,
						{ V2(x - 1, 0), V2(x + 4, 0), V2(x - 1 - 5, 36), V2(x - 6 - 5, 36) },
						{ fill = { "FFE04A", "FFB01F" } }
					)
				end
			end
			sparkle(s, -124, -28, 20, "FFFFFF")
			sparkle(s, 126, -26, 24, "FFFFFF")
		end,
	}

	-- Two hands, two directions, no confession.
	all.blameTitle = {
		text = { "FFFFFF", "D6F0FF" },
		line = "1C1257",
		size = 25,
		room = 168,
		drop = 2,
		paint = function(s)
			S.haze(s, 0, 0, 330, 130, "7CC4FF", 0.6)
			-- Speech bubble with a tail on both sides.
			local bubble = bend({
				V2(-88, -28),
				V2(-40, -36),
				V2(0, -37),
				V2(40, -36),
				V2(88, -28),
				V2(98, 2),
				V2(86, 31),
				V2(40, 38),
				V2(0, 39),
				V2(-40, 38),
				V2(-86, 31),
				V2(-98, 2),
			}, 4, true)
			local under = {}
			for i, p in ipairs(bubble) do
				under[i] = p + V2(0, 6)
			end
			both({ V2(40, 32), V2(76, 60), V2(66, 28) }, function(tail)
				poly(s, tail, { fill = { "3A5CE0" }, line = "1C1257", wide = 3 }, 1)
			end)
			poly(s, under, { fill = { "2B2F9A" }, line = "1C1257", wide = 3.2 })
			-- Two halves in two colours: they do not agree either.
			poly(s, bubble, { fill = { "7CD0FF", "3A7CF0", "3A4CE0" }, line = "1C1257", wide = 3.2, bevel = 6 })
			local half = {}
			for _, p in ipairs(bubble) do
				table.insert(half, V2(math.max(p.X, if p.Y > 0 then -7 else 7), p.Y))
			end
			poly(s, half, { fill = { "FFB0D0", "FF5F9A", "D83F9A" }, line = "1C1257", wide = 1.4 })
			stroke(s, { V2(7, -35), V2(-3, -8), V2(5, 6), V2(-7, 37) }, 3.4, 3.4, { fill = { "FFFFFF" } })
			-- A gloved hand that points outwards.
			local function hand(side: number, sleeve: { string })
				local function at(x: number, y: number): Vector2
					return V2(side * x, y)
				end
				local glove = { fill = { "FFFFFF", "FFF3E0", "E3CBB8" }, line = "2B1A3A", wide = 2.8, bevel = 5 }
				poly(
					s,
					{ at(78, -16), at(98, -20), at(98, 24), at(78, 20) },
					{ fill = sleeve, line = "2B1A3A", wide = 2.8, bevel = 4 },
					2
				)
				poly(
					s,
					bend(
						{ at(98, -20), at(116, -25), at(130, -18), at(134, 4), at(128, 24), at(112, 28), at(97, 22) },
						4,
						true
					),
					glove
				)
				stroke(s, { at(122, -10), at(146, -11), at(160, -11) }, 15, 12, glove)
				stroke(s, { at(108, -18), at(112, -32), at(118, -38) }, 13, 10, glove)
				for i = 0, 2 do
					stroke(s, { at(122, 3 + i * 9), at(134 - i * 2, 3 + i * 9) }, 11, 10, glove)
				end
				oval(s, side * 88, 3, 7, 7, { fill = { "FFF6C4", "FFC83D" }, line = "2B1A3A", wide = 1.6 })
			end
			hand(-1, { "FF9AC0", "E0407E" })
			hand(1, { "8FD8FF", "2F7BE0" })
			for side = -1, 1, 2 do
				for i = -1, 1 do
					stroke(s, {
						V2(side * 150, -30 + i * 2 + math.abs(i) * 3),
						V2(side * (156 + i * 5), -44 + math.abs(i) * 4),
					}, 3.4, 2, { fill = { "FFE27A" }, line = "2B1A3A", wide = 1.2 })
				end
			end
			-- Shifty eyes over the bubble.
			for side = -1, 1, 2 do
				oval(s, side * 32, -42, 44, 34, {
					fill = if side == -1 then { "BFE8FF", "5FA8FF" } else { "FFD0E4", "FF7AB0" },
					line = "1C1257",
					wide = 3,
					bevel = 5,
				})
				eyes(s, side * 32, -45, 8.5, 14, V2(side * -3.4, 1), "1C1257")
				stroke(s, { V2(side * 32 - 4, -32), V2(side * 32 + 4, -32) }, 2.2, 2.2, { fill = { "1C1257" } })
			end
		end,
	}

	-- Eight arms, nine deadlines.
	all.octopusTitle = {
		text = { "FFFFFF", "FFE3F2", "FFB8DC" },
		line = "3A0F4F",
		size = 25,
		room = 190,
		drop = 14,
		paint = function(s)
			S.haze(s, 0, 0, 336, 140, "B06BFF", 0.65)
			local skin = { fill = { "FFA8D8", "F0509E", "9A2FB0" }, line = "3A0F4F", wide = 2.8, bevel = 4 }
			local function arm(points: { Vector2 }, first: number, last: number, dots: number)
				local path = bend(points, 6)
				stroke(s, path, first, last, skin)
				for i = 1, dots do
					local k = math.floor(i / (dots + 1) * (#path - 1)) + 1
					local wide = first + (last - first) * k / #path
					oval(
						s,
						path[k].X,
						path[k].Y + wide * 0.18,
						wide * 0.42,
						wide * 0.34,
						{ fill = { "FFE3F2" }, line = "C03F8F", wide = 1.2 }
					)
				end
			end
			-- Tools first, so the arms can wrap around them.
			brush(s, V2(-112, 14), V2(-152, -56), 15, { "7CC4FF", "2F6BE0" }, { "FFE27A", "FF9A1F" })
			brush(s, V2(112, 14), V2(152, -56), 15, { "FFB0B8", "D03F5A" }, { "8FF5C8", "1FB57A" })
			for side = -1, 1, 2 do
				arm({
					V2(side * 20, -22),
					V2(side * 62, -30),
					V2(side * 92, -50),
					V2(side * 122, -38),
					V2(side * 138, -18),
					V2(side * 126, -8),
					V2(side * 118, -18),
				}, 17, 7, 5)
			end
			-- Head.
			poly(
				s,
				bend({
					V2(-36, -8),
					V2(-44, -34),
					V2(-38, -60),
					V2(-16, -74),
					V2(16, -74),
					V2(38, -60),
					V2(44, -34),
					V2(36, -8),
				}, 5, true),
				{
					fill = { "FFB0DC", "F0509E", "A82FB0" },
					line = "3A0F4F",
					wide = 3.2,
					bevel = 9,
					glow = "FF8AC8",
					reach = 9,
				}
			)
			for _, d in ipairs({ { -28, -58, 8 }, { -20, -66, 5 }, { 30, -56, 7 }, { 22, -65, 4 } }) do
				oval(s, d[1], d[2], d[3], d[3] * 0.8, { fill = { "FFE3F2" }, alpha = 0.8 })
			end
			eyes(s, 0, -40, 15, 22, V2(0, 2), "3A0F4F")
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(side * 5, -51), V2(side * 15, -54), V2(side * 27, -49) },
					6,
					5,
					{ fill = { "9A2FB0" }, line = "3A0F4F", wide = 1.4 }
				)
				stroke(
					s,
					bend(
						{ V2(0, -23), V2(side * 14, -19), V2(side * 27, -24), V2(side * 32, -33), V2(side * 26, -35) },
						4
					),
					8,
					2,
					{ fill = { ink } }
				)
			end
			-- Plate, then the arms that hold it.
			box(s, 0, 25, 224, 46, 15, { fill = { "2B0F5A" }, line = "1E0A3A", wide = 3 })
			box(
				s,
				0,
				19,
				224,
				46,
				15,
				{ fill = { "9A7CFF", "5A3FD8", "3A2299" }, line = "1E0A3A", wide = 3, bevel = 5, gloss = 0.22 }
			)
			for side = -1, 1, 2 do
				arm({
					V2(side * 92, 52),
					V2(side * 120, 56),
					V2(side * 138, 36),
					V2(side * 128, 10),
					V2(side * 108, 4),
					V2(side * 101, 14),
					V2(side * 110, 20),
				}, 17, 7, 5)
				arm(
					{ V2(side * 24, 52), V2(side * 44, 62), V2(side * 66, 58), V2(side * 74, 46), V2(side * 64, 40) },
					13,
					6,
					3
				)
			end
			-- Paint in the air.
			for i, d in ipairs({
				{ -92, -62, 9, "FFC21F" },
				{ 90, -64, 8, "3FD27F" },
				{ -160, -20, 7, "FF9A1F" },
				{ 162, -22, 7, "2FC98A" },
				{ -64, -58, 6, "3FB8FF" },
				{ 66, -52, 6, "FF5A6E" },
			}) do
				oval(
					s,
					d[1] :: number,
					d[2] :: number,
					d[3] :: number,
					(d[3] :: number) * 1.2,
					{ fill = { "FFFFFF", d[4] :: string }, line = "3A0F4F", wide = 1.8 },
					i * 30
				)
			end
			sparkle(s, 0, 56, 16, "FFFFFF")
		end,
	}

	-- A coin toss between a light bulb and a paper hat.
	all.geniusTitle = {
		text = { "FFFFFF", "FFFBE0" },
		line = "2B1A4A",
		size = 26,
		room = 186,
		drop = 10,
		paint = function(s)
			-- Two moods behind the plate.
			for i = 0, 8 do
				local a = rad(198 + i * 9)
				local tip = V2(-62 + cos(a) * 112, 2 + sin(a) * 86)
				local out = V2(-sin(a), cos(a)) * 6
				poly(
					s,
					{ V2(-62, -8) + out, tip, V2(-62, -8) - out },
					{ fill = { "FFF6A8" }, alpha = 0.5, glow = "FFE27A", reach = 4 }
				)
			end
			S.haze(s, -84, -20, 170, 110, "7CC4FF", 0.75)
			S.haze(s, 84, -20, 170, 110, "FF9A5A", 0.75)
			-- Bulb with a brain inside.
			box(s, -84, -13, 24, 16, 3, { fill = { "E9EEF8", "8F9CBC" }, line = "2B1A4A", wide = 2.4 })
			poly(
				s,
				bend({
					V2(-96, -20),
					V2(-102, -32),
					V2(-112, -44),
					V2(-108, -62),
					V2(-92, -70),
					V2(-76, -70),
					V2(-60, -62),
					V2(-56, -44),
					V2(-66, -32),
					V2(-72, -20),
				}, 4, true),
				{
					fill = { "FFFFFF", "FFF08A", "FFC83D" },
					line = "2B1A4A",
					wide = 3,
					bevel = 7,
					glow = "FFF08A",
					reach = 14,
				}
			)
			local brain = {}
			for i = 0, 35 do
				local a = i / 36 * pi * 2
				local r = 1 + 0.1 * math.abs(sin(a * 4))
				brain[i + 1] = V2(-84 + cos(a) * 18 * r, -48 + sin(a) * 13.5 * r)
			end
			poly(s, brain, { fill = { "FFC2DA", "FF7FB0" }, line = "8F1F5A", wide = 2, bevel = 4 })
			stroke(
				s,
				bend({ V2(-84, -61), V2(-81, -53), V2(-86, -46), V2(-83, -36) }, 4),
				2,
				2,
				{ fill = { "B83F7A" } }
			)
			stroke(s, bend({ V2(-96, -52), V2(-91, -55), V2(-90, -47) }, 4), 2, 1.6, { fill = { "B83F7A" } })
			stroke(s, bend({ V2(-73, -53), V2(-77, -47), V2(-71, -44) }, 4), 2, 1.6, { fill = { "B83F7A" } })
			-- Paper hat on a face that is thinking about nothing.
			oval(s, 84, -30, 58, 46, { fill = { "FFE9D0", "FFC08A", "F0985A" }, line = "2B1A4A", wide = 3, bevel = 6 })
			poly(
				s,
				{ V2(62, -46), V2(91, -75), V2(106, -44) },
				{ fill = { "FFFFFF", "FFE3E3", "F5B8C4" }, line = "2B1A4A", wide = 3, bevel = 4 },
				2
			)
			local swirl = {}
			for i = 0, 22 do
				local a = i / 22 * pi * 4.4
				swirl[i + 1] = V2(87 + cos(a) * i * 0.24, -53 + sin(a) * i * 0.24)
			end
			stroke(s, swirl, 1.9, 1.9, { fill = { "F0304A" } })
			oval(s, 91, -72, 10, 10, { fill = { "FF9AA8", "F0304A" }, line = "2B1A4A", wide = 2 })
			oval(s, 73, -35, 15, 16, { fill = { "FFFFFF" }, line = "2B1A4A", wide = 2 })
			oval(s, 95, -34, 11, 12, { fill = { "FFFFFF" }, line = "2B1A4A", wide = 2 })
			oval(s, 70, -38, 5, 5.6, { fill = { ink } })
			oval(s, 97, -31, 4.4, 5, { fill = { ink } })
			-- Tongue.
			stroke(s, { V2(75, -22), V2(84, -19), V2(95, -23) }, 2.6, 2.6, { fill = { "2B1A4A" } })
			-- Plate split by a bolt.
			local function half(side: number, low: number): { Vector2 }
				return {
					V2(side * 114, -4 + low),
					V2(side * 104, -16 + low),
					V2(12, -16 + low),
					V2(-4, 8 + low),
					V2(8, 10 + low),
					V2(-10, 38 + low),
					V2(side * 104, 38 + low),
					V2(side * 114, 26 + low),
				}
			end
			for side = -1, 1, 2 do
				poly(
					s,
					half(side, 6),
					{ fill = { if side == -1 then "14408F" else "9A3A0E" }, line = "2B1A4A", wide = 3.2 },
					1.5
				)
			end
			for side = -1, 1, 2 do
				poly(s, half(side, 0), {
					fill = if side == -1 then { "8FE0FF", "3A9CFF", "2F5FE0" } else { "FFD98A", "FF9A2E", "F0602E" },
					line = "2B1A4A",
					wide = 3.2,
					bevel = 5,
				}, 1.5)
			end
			-- Formulas on one side, doodles on the other.
			for i = 0, 3 do
				local x = -98 + i * 22
				local y = if i % 2 == 0 then -8 else 31
				stroke(s, { V2(x - 4, y), V2(x + 4, y) }, 2, 2, { fill = { "FFFFFF" }, alpha = 0.7 })
				if i % 2 == 0 then
					stroke(s, { V2(x, y - 4), V2(x, y + 4) }, 2, 2, { fill = { "FFFFFF" }, alpha = 0.7 })
				else
					stroke(s, { V2(x - 4, y - 4), V2(x + 4, y - 4) }, 2, 2, { fill = { "FFFFFF" }, alpha = 0.7 })
				end
				oval(s, 34 + i * 21, if i % 2 == 0 then -8 else 31, 7, 7, { line = "FFFFFF", wide = 1.8 })
			end
			poly(s, { V2(16, -34), V2(-12, 8), V2(-1, 9), V2(-17, 52), V2(18, 5), V2(6, 4), V2(24, -34) }, {
				fill = { "FFFFFF", "FFE75A", "FFB01F" },
				line = "2B1A4A",
				wide = 2.6,
				bevel = 3,
				glow = "FFF08A",
				reach = 10,
			}, 1)
			sparkle(s, -134, -50, 22, "FFFFFF")
			sparkle(s, -36, -44, 14, "FFFFFF")
			-- Tumbleweed thoughts.
			for i = 0, 2 do
				oval(
					s,
					124 + i * 9,
					-44 - i * 10,
					5 + i * 3.4,
					5 + i * 2.8,
					{ fill = { "FFFFFF" }, line = "2B1A4A", wide = 1.8 }
				)
			end
		end,
	}

	return all
end
