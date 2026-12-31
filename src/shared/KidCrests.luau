--!strict
-- Crests for the dragon titles, the school titles and the operators. Works like FunCrests.
type Kit = { stencil: any, sparkle: (any, number, number, number, string) -> (), both: any }

local V2 = Vector2.new
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi

return function(kit: Kit): { [string]: any }
	local S = kit.stencil
	local poly, box, oval, stroke, star, bend = S.poly, S.box, S.oval, S.stroke, S.star, S.bend
	local sparkle, both = kit.sparkle, kit.both
	local all: { [string]: any } = {}

	local function eyes(s: any, x: number, y: number, gap: number, wide: number, look: Vector2, line: string)
		for side = -1, 1, 2 do
			oval(s, x + side * gap, y, wide, wide * 1.12, { fill = { "FFFFFF", "E4EAFB" }, line = line, wide = 2 })
			oval(s, x + side * gap + look.X, y + look.Y, wide * 0.52, wide * 0.62, { fill = { line } })
			oval(
				s,
				x + side * gap + look.X + wide * 0.11,
				y + look.Y - wide * 0.15,
				wide * 0.18,
				wide * 0.19,
				{ fill = { "FFFFFF" } }
			)
		end
	end

	-- A plate with a thick lower edge.
	local function plate(
		s: any,
		y: number,
		wide: number,
		tall: number,
		round: number,
		fill: { string },
		deep: string,
		line: string
	)
		box(s, 0, y + 6, wide, tall, round, { fill = { deep }, line = line, wide = 3.2 })
		box(s, 0, y, wide, tall, round, { fill = fill, line = line, wide = 3.2, bevel = 5, gloss = 0.22 })
	end

	-- A zigzag bolt that points down, `tall` high.
	local function zap(s: any, x: number, y: number, tall: number, lean: number, fill: { string }, line: string)
		local k = tall / 100
		local function at(a: number, b: number): Vector2
			local c, d = cos(rad(lean)), sin(rad(lean))
			return V2(x + (a * c - b * d) * k, y + (a * d + b * c) * k)
		end
		poly(
			s,
			{ at(14, -50), at(-26, 6), at(-4, 6), at(-20, 50), at(28, -12), at(5, -12), at(30, -50) },
			{ fill = fill, line = line, wide = 2.8, bevel = 4, glow = fill[2], reach = 9 },
			1
		)
	end

	-- A small round dragon that holds on to the plate. `side` 1 looks to the left.
	local function baby(s: any, x: number, y: number, side: number, tones: { string }, line: string)
		local function at(a: number, b: number): Vector2
			return V2(x + a * side, y + b)
		end
		local skin = { fill = tones, line = line, wide = 2.8, bevel = 6 }
		-- Wing, horns, ears.
		poly(
			s,
			bend(
				{ at(18, 14), at(29, -14), at(41, -26), at(38, -6), at(44, 6), at(35, 12), at(36, 26), at(28, 24) },
				3,
				true
			),
			{ fill = { "FFE27A", "FF9A1F" }, line = line, wide = 2.6, bevel = 3 },
			1
		)
		for i = -1, 1, 2 do
			poly(
				s,
				{ at(i * 9 - 5, -21), at(i * 18, -44), at(i * 9 + 8, -19) },
				{ fill = { "FFFBE0", "FFC83D", "E8861F" }, line = line, wide = 2.6, bevel = 3 },
				2
			)
		end
		oval(s, x, y, 56, 50, skin)
		oval(s, x - side * 9, y + 11, 34, 23, { fill = { "FFF8DC", "FFE3A8" }, line = line, wide = 2 })
		for i = -1, 1, 2 do
			oval(s, x - side * 9 + i * 6, y + 6, 3.6, 3, { fill = { line } })
		end
		stroke(s, { at(-19, 14), at(-9, 18), at(2, 13) }, 2.2, 2.2, { fill = { line } })
		poly(s, { at(-4, 16), at(2, 14), at(0, 22) }, { fill = { "FFFFFF" }, line = line, wide = 1.4 })
		eyes(s, x - side * 5, y - 7, 11, 15, V2(-side * 1.5, 1), line)
		oval(s, x + side * 17, y + 7, 9, 6, { fill = { "FF8AA8" }, alpha = 0.75 })
	end

	all.tamerTitle = {
		text = { "FFFFFF", "FFF6C4" },
		line = "0B3A4A",
		size = 27,
		room = 180,
		drop = 14,
		paint = function(s)
			S.haze(s, 0, 0, 336, 140, "5FF0B8", 0.6)
			-- Hoop of fire behind the plate: the oldest trick there is.
			for i = 0, 15 do
				local a = i / 16 * pi * 2
				local spot = V2(cos(a) * 48, -12 + sin(a) * 42)
				local out = V2(cos(a), sin(a))
				local side = V2(-out.Y, out.X)
				local long = 12 + i % 3 * 4
				poly(
					s,
					bend({ spot - side * 9, spot + out * long + side * 5, spot + side * 9, spot - out * 6 }, 3, true),
					{ fill = { "FFE75A", "FF9A1F", "FF5A2B" }, line = "7A1F0A", wide = 2.2, glow = "FF9A1F", reach = 7 }
				)
			end
			local hoop = {}
			for i = 0, 40 do
				local a = i / 40 * pi * 2
				hoop[i + 1] = V2(cos(a) * 46, -12 + sin(a) * 40)
			end
			stroke(s, hoop, 9, 9, { fill = { "FFF6C4", "FFC83D", "C9781A" }, line = "7A1F0A", wide = 2.4 })
			-- An egg in the middle of the act.
			poly(
				s,
				bend(
					{ V2(0, -58), V2(17, -44), V2(23, -24), V2(12, -6), V2(-12, -6), V2(-23, -24), V2(-17, -46) },
					5,
					true
				),
				{ fill = { "FFFFFF", "C8F5FF", "7CC4F0" }, line = "0B3A4A", wide = 3, bevel = 7 }
			)
			for i, d in ipairs({ { -9, -44, 8 }, { 8, -35, 10 }, { -11, -25, 7 } }) do
				oval(s, d[1], d[2], d[3], d[3] * 0.9, { fill = { ({ "FF7AA8", "FFB01F", "7A5CFF" })[i] } })
			end
			stroke(
				s,
				{ V2(-19, -20), V2(-11, -14), V2(-4, -21), V2(4, -14), V2(12, -21), V2(20, -16) },
				2.4,
				2.4,
				{ fill = { "0B3A4A" } }
			)
			plate(s, 16, 226, 48, 15, { "5FF0B8", "1FB58A", "0E7F80" }, "0B4F5A", "0B2F3F")
			baby(s, -122, -6, -1, { "FFB0A0", "FF5A5A", "D02A4F" }, "4A0F24")
			baby(s, 122, -6, 1, { "BFE8FF", "4FA8FF", "2A62D8" }, "0F2458")
			for side = -1, 1, 2 do
				for i = 0, 1 do
					oval(s, side * (101 + i * 16), 24 + i * 3, 17, 14, {
						fill = if side == -1 then { "FF9A8A", "E0405A" } else { "8FD0FF", "2F7BE0" },
						line = "0B2F3F",
						wide = 2.4,
						bevel = 3,
					})
				end
			end
			sparkle(s, -84, -50, 20, "FFE27A")
			sparkle(s, 86, -52, 20, "FFE27A")
		end,
	}

	all.kingTitle = {
		text = { "FFFFFF", "FFF6C4", "FFD75E" },
		line = "5A0A1E",
		size = 27,
		room = 184,
		drop = 14,
		paint = function(s)
			S.haze(s, 0, 0, 336, 146, "FFC83D", 0.7)
			-- The body of the dragon coils behind the plate.
			local function coil(points: { Vector2 }, first: number, last: number)
				local path = bend(points, 8)
				stroke(
					s,
					path,
					first,
					last,
					{ fill = { "FFE27A", "F5A31F", "D9621A" }, line = "5A0A1E", wide = 3, bevel = 5 }
				)
				for i = 3, #path - 2, 3 do
					local wide = first + (last - first) * i / #path
					local way = (path[i + 1] - path[i - 1]).Unit
					local out = V2(way.Y, -way.X)
					stroke(
						s,
						{ path[i] - out * wide * 0.3, path[i] + way * wide * 0.16, path[i] + out * wide * 0.3 },
						2,
						2,
						{ fill = { "B8501A" }, alpha = 0.7 }
					)
				end
			end
			coil({ V2(36, -34), V2(80, -51), V2(124, -44), V2(140, -10), V2(130, 30), V2(104, 40) }, 30, 22)
			coil({ V2(-36, -34), V2(-80, -51), V2(-124, -44), V2(-140, -10), V2(-132, 26), V2(-108, 40) }, 30, 16)
			for side = -1, 1, 2 do
				for i, p in ipairs({ V2(68, -61), V2(98, -63), V2(127, -53), V2(146, -30), V2(152, -4) }) do
					local a = rad(-100 + i * 22)
					local tip = V2(side * (p.X + cos(a) * 12), p.Y + sin(a) * 12)
					poly(s, {
						V2(side * (p.X - 9), p.Y + 6),
						tip,
						V2(side * (p.X + 8), p.Y + 12),
					}, { fill = { "FF8A5A", "E02F45" }, line = "5A0A1E", wide = 2.2 }, 2)
				end
			end
			plate(s, 18, 228, 48, 10, { "FF6A5A", "D9203F", "8F1238" }, "5A0A24", "3A0618")
			-- Cloud scrolls at both ends of the plate.
			for side = -1, 1, 2 do
				oval(
					s,
					side * 112,
					40,
					44,
					28,
					{ fill = { "FFFFFF", "FFE3D6" }, line = "5A0A1E", wide = 2.6, bevel = 5 }
				)
				oval(
					s,
					side * 134,
					44,
					34,
					24,
					{ fill = { "FFFFFF", "FFD6C8" }, line = "5A0A1E", wide = 2.6, bevel = 5 }
				)
				local curl = {}
				for i = 0, 16 do
					local a = i / 16 * pi * 3
					curl[i + 1] = V2(side * (112 + cos(a) * (2 + i * 0.5)), 40 + sin(a) * (2 + i * 0.4))
				end
				stroke(s, curl, 2.2, 2.2, { fill = { "FF9A7A" } })
			end
			-- Head: mane first, then antlers, whiskers and the face.
			for i = 0, 10 do
				local a = rad(-180 + i * 18)
				local root = V2(cos(a) * 30, -36 + sin(a) * 24)
				local side = V2(-sin(a), cos(a)) * 9
				poly(
					s,
					{ root - side, V2(cos(a) * 54, -36 + sin(a) * 37), root + side },
					{ fill = { "FF8A3D", "E02F45" }, line = "5A0A1E", wide = 2.4, bevel = 3 },
					2
				)
			end
			both(
				{ V2(12, -52), V2(24, -60), V2(22, -71), V2(29, -64), V2(44, -72), V2(37, -58), V2(24, -48) },
				function(horn)
					poly(
						s,
						horn,
						{ fill = { "FFFBE0", "FFC83D", "C9781A" }, line = "5A0A1E", wide = 2.6, bevel = 3 },
						1.5
					)
				end
			)
			oval(s, 0, -40, 64, 48, { fill = { "FFF08A", "FFC21F", "F08A1F" }, line = "5A0A1E", wide = 3.2, bevel = 7 })
			for side = -1, 1, 2 do
				stroke(
					s,
					bend({
						V2(side * 16, -20),
						V2(side * 48, -14),
						V2(side * 62, -26),
						V2(side * 76, -18),
						V2(side * 90, -30),
					}, 6),
					5,
					1.6,
					{ fill = { "FFF6C4", "FFC83D" }, line = "5A0A1E", wide = 1.8 }
				)
				stroke(
					s,
					{ V2(side * 5, -51), V2(side * 16, -57), V2(side * 30, -55) },
					8,
					3,
					{ fill = { "E02F45" }, line = "5A0A1E", wide = 1.6 }
				)
			end
			eyes(s, 0, -44, 14, 17, V2(0, 1), "3A0618")
			oval(s, 0, -22, 50, 24, { fill = { "FFE27A", "FFB01F" }, line = "5A0A1E", wide = 2.8, bevel = 5 })
			for side = -1, 1, 2 do
				oval(s, side * 9, -27, 7, 5, { fill = { "5A0A1E" } })
				poly(
					s,
					{ V2(side * 11, -14), V2(side * 19, -15), V2(side * 15, -5) },
					{ fill = { "FFFFFF" }, line = "5A0A1E", wide = 1.6 }
				)
			end
			stroke(s, { V2(-19, -16), V2(0, -12), V2(19, -16) }, 2.4, 2.4, { fill = { "5A0A1E" } })
			sparkle(s, 0, -62, 14, "FFFFFF")
			sparkle(s, -104, -26, 16, "FFFFFF")
			sparkle(s, 106, -24, 16, "FFFFFF")
		end,
	}

	all.boltTitle = {
		text = { "FFFFFF", "E3FBFF", "8FECFF" },
		line = "14093F",
		size = 33,
		room = 150,
		drop = 6,
		turn = -3,
		paint = function(s)
			S.haze(s, 0, 0, 336, 146, "5AD8FF", 0.75)
			-- Speed: the plate leaves itself behind.
			for i = 3, 1, -1 do
				local x = -i * 13
				poly(s, { V2(-92 + x, -26), V2(104 + x, -32), V2(94 + x, 34), V2(-104 + x, 36) }, {
					fill = { ({ "3FE0FF", "7A5CFF", "C05CFF" })[i] },
					alpha = 0.85 - i * 0.18,
					line = "14093F",
					wide = 2,
				}, 4)
			end
			poly(
				s,
				{ V2(-92, -20), V2(106, -26), V2(96, 42), V2(-104, 44) },
				{ fill = { "2A1470" }, line = "14093F", wide = 3.2 },
				5
			)
			poly(s, { V2(-92, -26), V2(106, -32), V2(96, 36), V2(-104, 38) }, {
				fill = { "8A5CFF", "4A2FD0", "2A1A80" },
				line = "14093F",
				wide = 3.2,
				bevel = 6,
				gloss = 0.2,
			}, 5)
			zap(s, -70, -24, 88, 8, { "FFFFFF", "FFE93F", "FF9A1F" }, "4A1F00")
			zap(s, -128, 34, 50, 14, { "FFFFFF", "7CF0FF", "2F9CFF" }, "0F2458")
			-- The hand: four fingers of lightning round a pencil that glows.
			local glove = {
				fill = { "FFF6A8", "FFD02E", "FF9A1F" },
				line = "4A1F00",
				wide = 3,
				bevel = 5,
				glow = "FFE93F",
				reach = 9,
			}
			stroke(
				s,
				{ V2(84, 34), V2(140, -58) },
				13,
				13,
				{ fill = { "FF8AC0", "E02F7A" }, line = "4A0F2F", wide = 2.6 }
			)
			poly(
				s,
				{ V2(134, -61), V2(146, -55), V2(150, -74) },
				{ fill = { "FFF3D6", "F0C48A" }, line = "4A0F2F", wide = 2.4 },
				1
			)
			oval(s, 148.5, -70, 5, 6, { fill = { "2B1040" } })
			oval(s, 128, 4, 48, 46, glove)
			for i = 0, 3 do
				local y = -14 + i * 11
				stroke(s, { V2(122, y), V2(104, y + 1), V2(98, y + 7) }, 12, 10, glove)
			end
			stroke(s, { V2(132, -10), V2(118, -22), V2(106, -22) }, 13, 11, glove)
			for i, a in ipairs({ -30, 0, 32 }) do
				zap(s, 154, a, 24 + i % 2 * 6, -70 + i * 6, { "FFFFFF", "FFE93F" }, "4A1F00")
			end
			-- Sparks on the other side.
			for i, d in ipairs({ { -128, -40, 18 }, { -140, 8, 14 }, { -120, 48, 18 }, { 20, -52, 16 } }) do
				sparkle(s, d[1], d[2], d[3], if i % 2 == 0 then "FFE27A" else "9CF4FF")
			end
		end,
	}

	all.sharkTitle = {
		text = { "FFFFFF", "D6F6FF" },
		line = "0A2A5A",
		size = 26,
		room = 178,
		drop = 12,
		paint = function(s)
			S.haze(s, 0, 0, 336, 140, "7CE0FF", 0.6)
			-- Dorsal fin and tail, coming fast.
			local skin = { fill = { "8FD0FF", "3F8CF0", "1F5FC8" }, line = "0A2A5A", wide = 3, bevel = 6 }
			poly(s, bend({ V2(-52, -24), V2(-40, -58), V2(-12, -72), V2(-16, -46), V2(2, -24) }, 4, true), skin, 1)
			poly(
				s,
				bend({
					V2(100, -8),
					V2(128, -28),
					V2(154, -60),
					V2(158, -28),
					V2(148, -2),
					V2(158, 24),
					V2(150, 44),
					V2(124, 24),
					V2(100, 14),
				}, 4, true),
				skin,
				1
			)
			-- Body is the plate.
			poly(
				s,
				bend({
					V2(-150, -10),
					V2(-128, -34),
					V2(-88, -38),
					V2(0, -34),
					V2(80, -26),
					V2(118, -4),
					V2(116, 14),
					V2(80, 42),
					V2(0, 50),
					V2(-84, 46),
					V2(-128, 34),
				}, 5, true),
				{ fill = { "7CC4FF", "2F7BE8", "1C52B8" }, line = "0A2A5A", wide = 3.4, bevel = 8, gloss = 0.15 }
			)
			poly(
				s,
				bend(
					{ V2(-126, 27), V2(-84, 34), V2(0, 38), V2(76, 33), V2(98, 24), V2(74, 41), V2(0, 48), V2(-84, 44) },
					4,
					true
				),
				{ fill = { "FFFFFF", "CFE6FA" } }
			)
			-- Mouth wide open.
			poly(
				s,
				bend({ V2(-156, -6), V2(-124, -2), V2(-100, 8), V2(-108, 24), V2(-134, 32), V2(-146, 22) }, 4, true),
				{ fill = { "B01F4F", "6A0F33" }, line = "0A2A5A", wide = 3 }
			)
			oval(s, -124, 23, 26, 11, { fill = { "FF7A9A" } }, -14)
			for i = 0, 4 do
				local x = -149 + i * 9.5
				local y = -4 + i * i * 0.55
				poly(
					s,
					{ V2(x - 4, y), V2(x + 5, y + 1.4), V2(x, y + 11) },
					{ fill = { "FFFFFF" }, line = "0A2A5A", wide = 1.4 }
				)
				if i < 4 then
					poly(
						s,
						{ V2(x + 2, 29 - i), V2(x + 11, 30 - i), V2(x + 7, 20 - i) },
						{ fill = { "FFFFFF" }, line = "0A2A5A", wide = 1.4 }
					)
				end
			end
			eyes(s, -112, -18, 0, 17, V2(-3, 1), "0A2A5A")
			stroke(s, { V2(-126, -26), V2(-113, -31), V2(-100, -26) }, 6, 4, { fill = { "0A2A5A" } })
			for i = 0, 2 do
				stroke(
					s,
					{ V2(-92 + i * 7, -14), V2(-95 + i * 7, -2), V2(-92 + i * 7, 9) },
					2.6,
					2.6,
					{ fill = { "0A2A5A" }, alpha = 0.7 }
				)
			end
			-- The one who is faster, riding on its back with a scarf in the wind.
			stroke(
				s,
				bend({ V2(58, -46), V2(80, -56), V2(98, -48), V2(116, -58) }, 5),
				9,
				5,
				{ fill = { "FF7A5A", "E02F45" }, line = "0A2A5A", wide = 2.2 }
			)
			oval(s, 44, -38, 36, 30, { fill = { "FFE27A", "FFB01F" }, line = "0A2A5A", wide = 2.8, bevel = 5 })
			oval(s, 44, -56, 32, 30, { fill = { "FFF3D6", "FFCF9A" }, line = "0A2A5A", wide = 2.8, bevel = 5 })
			for side = -1, 1, 2 do
				oval(s, 40 + side * 8, -58, 14, 13, { fill = { "D6FBFF", "4FC8FF" }, line = "0A2A5A", wide = 2.4 })
			end
			stroke(s, { V2(35, -47), V2(42, -44), V2(49, -48) }, 2.4, 2.4, { fill = { "0A2A5A" } })
			stroke(s, { V2(32, -38), V2(16, -46) }, 7, 6, { fill = { "FFCF9A" }, line = "0A2A5A", wide = 2 })
			-- Water.
			for i = 0, 7 do
				local x = -140 + i * 40
				local y = 54 + i % 2 * 5
				stroke(
					s,
					bend({ V2(x - 18, y), V2(x - 6, y - 7), V2(x + 6, y), V2(x + 18, y - 6) }, 4),
					5,
					3,
					{ fill = { "FFFFFF", "9CE8FF" }, line = "1C52B8", wide = 1.4 }
				)
			end
			for _, d in ipairs({ { -160, -34, 12 }, { -146, -52, 8 }, { 134, 54, 10 }, { -76, -52, 9 } }) do
				oval(s, d[1], d[2], d[3], d[3], { fill = { "FFFFFF", "9CE0FF" }, line = "2F7BE8", wide = 1.6 })
			end
		end,
	}

	all.homeworkTitle = {
		text = { "FFFFFF", "FFF6D6" },
		line = "4A1238",
		size = 25,
		room = 184,
		drop = 18,
		paint = function(s)
			-- An open exercise book. Not one answer, but a very good dragon.
			S.haze(s, 0, 0, 330, 130, "FFB0D0", 0.55)
			for side = -1, 1, 2 do
				local page = bend({ V2(0, -56), V2(side * 60, -66), V2(side * 136, -58) }, 6)
				local low = bend({ V2(side * 140, 38), V2(side * 60, 30), V2(0, 40) }, 6)
				local both_ = {}
				for _, p in ipairs(page) do
					table.insert(both_, p)
				end
				for _, p in ipairs(low) do
					table.insert(both_, p)
				end
				poly(s, both_, { fill = { "FFFFFF", "E6EEFA" }, line = "3A2A5A", wide = 3, bevel = 3 }, 1)
				for i = 0, 4 do
					stroke(
						s,
						{ V2(side * 14, -42 + i * 13), V2(side * 70, -50 + i * 13), V2(side * 126, -43 + i * 13) },
						1.4,
						1.4,
						{ fill = { "8FB8F0" }, alpha = 0.75 }
					)
				end
			end
			stroke(s, { V2(0, -56), V2(0, 34) }, 3, 3, { fill = { "3A2A5A" }, alpha = 0.6 })
			-- "1 + 1 =" and a red question mark.
			local function mark(a: Vector2, b: Vector2, tone: string, wide: number)
				stroke(s, { a, b }, wide, wide, { fill = { tone } })
			end
			mark(V2(-118, -46), V2(-118, -26), "2B2140", 4)
			mark(V2(-106, -36), V2(-92, -36), "2B2140", 4)
			mark(V2(-99, -43), V2(-99, -29), "2B2140", 4)
			mark(V2(-82, -47), V2(-82, -27), "2B2140", 4)
			mark(V2(-70, -40), V2(-56, -40), "2B2140", 4)
			mark(V2(-70, -32), V2(-56, -32), "2B2140", 4)
			stroke(
				s,
				bend({ V2(-44, -46), V2(-36, -53), V2(-27, -46), V2(-35, -37), V2(-35, -31) }, 5),
				5,
				4,
				{ fill = { "F02F4F" } }
			)
			oval(s, -35, -23, 5.6, 5.6, { fill = { "F02F4F" } })
			-- The dragon, in crayon.
			local tail = bend({ V2(120, -20), V2(128, -40), V2(112, -44), V2(104, -28), V2(88, -20) }, 5)
			stroke(s, tail, 4, 12, { fill = { "3FD28F" }, line = "0E6A4A", wide = 2.4 })
			oval(s, 76, -26, 50, 34, { fill = { "8FF5B8", "2FB87A" }, line = "0E6A4A", wide = 2.8, bevel = 4 })
			oval(s, 46, -42, 38, 32, { fill = { "8FF5B8", "2FB87A" }, line = "0E6A4A", wide = 2.8, bevel = 4 })
			for i = 0, 3 do
				poly(
					s,
					{ V2(58 + i * 12, -46 + i * 3), V2(68 + i * 12, -60 + i * 4), V2(72 + i * 12, -41 + i * 3) },
					{ fill = { "FFC83D", "FF8A1F" }, line = "7A3208", wide = 2 },
					1
				)
			end
			eyes(s, 42, -46, 7, 11, V2(-1, 1), "0E3A2A")
			stroke(s, { V2(33, -34), V2(42, -31), V2(52, -36) }, 2.4, 2.4, { fill = { "0E3A2A" } })
			poly(
				s,
				bend({ V2(27, -36), V2(14, -46), V2(4, -38), V2(10, -34), V2(4, -26), V2(16, -28) }, 3, true),
				{ fill = { "FFF27A", "FF9A1F", "F0304A" }, line = "8A1F0A", wide = 2, glow = "FFB01F", reach = 5 }
			)
			-- Name on a big eraser band, pencil below.
			plate(s, 20, 228, 48, 12, { "FFA0C8", "F0508F", "C02F7A" }, "8A1A54", "4A1238")
			for side = -1, 1, 2 do
				poly(
					s,
					{ V2(side * 100, -4), V2(side * 114, -4), V2(side * 114, 44), V2(side * 100, 44) },
					{ fill = { "7CC4FF", "2F6BE0" }, line = "4A1238", wide = 2.4 },
					3
				)
			end
			stroke(
				s,
				{ V2(-150, 58), V2(-112, -4) },
				15,
				15,
				{ fill = { "FFE27A", "FFB01F" }, line = "5A2A08", wide = 2.8 }
			)
			poly(
				s,
				{ V2(-157, 55), V2(-143, 63), V2(-161, 75) },
				{ fill = { "FFF3D6", "F0C48A" }, line = "5A2A08", wide = 2.4 },
				1
			)
			oval(s, -158, 71, 6, 6, { fill = { "2B2140" } })
			stroke(s, { V2(-114, -1), V2(-109, -9) }, 15, 15, { fill = { "FF8AA8" }, line = "5A2A08", wide = 2.6 })
			sparkle(s, 140, 50, 22, "FFE27A")
			sparkle(s, 132, -64, 16, "FFFFFF")
		end,
	}

	all.lunchTitle = {
		text = { "FFFFFF", "FFF6C4", "FFE04A" },
		line = "6A1A08",
		size = 31,
		room = 160,
		drop = 15,
		paint = function(s)
			S.haze(s, 0, -6, 330, 140, "FFD02E", 0.65)
			-- Steam and rays.
			for i = 0, 10 do
				local a = rad(-170 + i * 16)
				local out = V2(cos(a), sin(a))
				local side = V2(-out.Y, out.X)
				poly(
					s,
					{ out * 30 - side * 5, V2(out.X * 160, out.Y * 76), out * 30 + side * 5 },
					{ fill = { "FFF6A8", "FFC83D" }, alpha = 0.55 }
				)
			end
			-- The tray.
			box(s, 0, -14, 250, 78, 18, { fill = { "6F7FA8" }, line = "26305A", wide = 3.2 })
			box(
				s,
				0,
				-20,
				250,
				78,
				18,
				{ fill = { "F4F8FF", "C2CEE6", "9AA9CC" }, line = "26305A", wide = 3.2, bevel = 6 }
			)
			for _, d in ipairs({ { -80, -30, 74, 46 }, { 0, -36, 70, 34 }, { 80, -30, 74, 46 } }) do
				box(s, d[1], d[2], d[3], d[4], 11, { fill = { "A9B8D8", "DCE6F6" }, line = "6F7FA8", wide = 2 })
			end
			-- Rice with a flag.
			oval(
				s,
				-80,
				-34,
				58,
				40,
				{ fill = { "FFFFFF", "F0F0FA", "CFD4EA" }, line = "5A5F8A", wide = 2.6, bevel = 6 }
			)
			for i, p in ipairs({ V2(-96, -40), V2(-84, -47), V2(-70, -42), V2(-90, -30), V2(-74, -30) }) do
				oval(s, p.X, p.Y, 7, 4, { fill = { "FFFFFF" }, line = "C2C8E0", wide = 1 }, i * 40)
			end
			stroke(s, { V2(-80, -50), V2(-80, -75) }, 3, 3, { fill = { "8A4A1A" } })
			poly(
				s,
				{ V2(-79, -76), V2(-54, -70), V2(-79, -60) },
				{ fill = { "FF7A6A", "E02F45" }, line = "6A0F24", wide = 2.2 },
				1
			)
			-- A sausage octopus.
			for i = -2, 2 do
				stroke(
					s,
					{ V2(i * 6, -34), V2(i * 9, -24), V2(i * 11, -26) },
					6,
					4,
					{ fill = { "FF7A5A" }, line = "7A1F0A", wide = 1.8 }
				)
			end
			oval(s, 0, -45, 34, 32, { fill = { "FFB08A", "FF6A4A", "D03A2A" }, line = "7A1F0A", wide = 2.6, bevel = 5 })
			eyes(s, 0, -46, 7, 9, V2(0, 1), "4A0F08")
			stroke(s, { V2(-4, -37), V2(0, -35), V2(4, -37) }, 2, 2, { fill = { "4A0F08" } })
			-- A drumstick.
			stroke(
				s,
				{ V2(96, -28), V2(114, -14) },
				7,
				7,
				{ fill = { "FFFFFF", "F0E6D0" }, line = "7A3208", wide = 2.2 }
			)
			oval(s, 116, -10, 10, 9, { fill = { "FFFFFF" }, line = "7A3208", wide = 2 })
			oval(
				s,
				80,
				-38,
				50,
				36,
				{ fill = { "FFD08A", "E8862A", "A84A0E" }, line = "7A3208", wide = 2.8, bevel = 6 },
				34
			)
			stroke(s, { V2(66, -46), V2(74, -51) }, 5, 3, { fill = { "FFFFFF" }, alpha = 0.6 })
			-- Plate, then a medal for speed.
			plate(s, 22, 196, 50, 14, { "FFB04A", "FF6A2B", "D0301F" }, "8A1A10", "5A0F08")
			both(
				{ V2(104, 26), V2(132, 14), V2(158, 20), V2(146, 32), V2(158, 46), V2(128, 48), V2(104, 40) },
				function(tail)
					poly(s, tail, { fill = { "FFE27A", "FFB01F" }, line = "6A1A08", wide = 2.8, bevel = 3 }, 1)
				end
			)
			-- Spoon and fork salute.
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(side * 140, 6), V2(side * 150, -40) },
					6,
					6,
					{ fill = { "F4F8FF", "9AA9CC" }, line = "26305A", wide = 2.2 }
				)
			end
			oval(s, 152, -54, 20, 28, { fill = { "FFFFFF", "B8C6E0" }, line = "26305A", wide = 2.6, bevel = 4 }, 12)
			for i = -1, 1 do
				stroke(
					s,
					{ V2(-151 + i * 6, -46), V2(-154 + i * 7, -66) },
					4,
					3,
					{ fill = { "FFFFFF", "B8C6E0" }, line = "26305A", wide = 1.8 }
				)
			end
			sparkle(s, 40, -66, 20, "FFFFFF")
		end,
	}

	all.fartTitle = {
		text = { "FFFFFF", "F4FFD0" },
		line = "2A4A08",
		size = 25,
		room = 178,
		drop = 6,
		paint = function(s)
			S.haze(s, 0, 0, 336, 146, "C8F06A", 0.65)
			-- One cloud, clearly not from here.
			local puffs = {
				{ -96, -20, 66 },
				{ -58, -38, 62 },
				{ -8, -42, 70 },
				{ 46, -38, 64 },
				{ 92, -20, 66 },
				{ 104, 14, 60 },
				{ 62, 34, 62 },
				{ 8, 40, 66 },
				{ -48, 36, 64 },
				{ -100, 16, 62 },
			}
			for _, p in ipairs(puffs) do
				oval(s, p[1], p[2] + 5, p[3], p[3] * 0.82, { fill = { "5A8A1A" }, line = "2A4A08", wide = 6 })
			end
			for _, p in ipairs(puffs) do
				oval(s, p[1], p[2], p[3], p[3] * 0.82, { fill = { "F4FFB0", "B8E84A", "7AB82A" }, bevel = 6 })
			end
			oval(s, 0, 2, 206, 74, { fill = { "B8E84A", "8FCF2F", "6FAF24" } })
			-- Smell.
			for i, x in ipairs({ -128, -70, 78, 134 }) do
				local y = if i % 3 == 1 then -40 else -58
				stroke(
					s,
					bend({ V2(x, y + 22), V2(x - 7, y + 10), V2(x + 6, y), V2(x - 3, y - 12) }, 5),
					5,
					2,
					{ fill = { "9AD83F" }, line = "2A4A08", wide = 1.6 }
				)
			end
			-- Somebody who whistles and looks away.
			oval(s, -132, 26, 58, 54, { fill = { "FFF3D6", "FFCF9A", "F0A86A" }, line = "4A2408", wide = 3, bevel = 6 })
			poly(
				s,
				bend({
					V2(-160, 18),
					V2(-154, -4),
					V2(-134, -10),
					V2(-112, -2),
					V2(-105, 16),
					V2(-122, 8),
					V2(-136, 12),
					V2(-146, 6),
				}, 4, true),
				{ fill = { "8A5A2A", "5A3214" }, line = "3A1C08", wide = 2.6, bevel = 4 }
			)
			eyes(s, -132, 21, 10, 14, V2(-4, -2), "3A1C08")
			for side = -1, 1, 2 do
				oval(s, -132 + side * 19, 33, 11, 7, { fill = { "FF8A7A" }, alpha = 0.8 })
			end
			oval(s, -134, 38, 9, 9, { fill = { "7A1F24" }, line = "3A1C08", wide = 2 })
			for i = 0, 1 do
				local x, y = -160 + i * 3, 52 - i * 74
				oval(s, x, y, 8, 6, { fill = { "2A4A08" } }, -18)
				stroke(s, { V2(x + 3.4, y), V2(x + 4, y - 15), V2(x + 11, y - 11) }, 2.4, 2.4, { fill = { "2A4A08" } })
			end
			-- A dog that knows.
			for side = -1, 1, 2 do
				poly(
					s,
					bend({
						V2(134 + side * 12, 8),
						V2(134 + side * 26, 8),
						V2(134 + side * 31, 28),
						V2(134 + side * 24, 38),
						V2(134 + side * 15, 24),
					}, 4, true),
					{ fill = { "A8683A", "6A3A1A" }, line = "3A1C08", wide = 2.6 }
				)
			end
			oval(s, 134, 26, 50, 48, { fill = { "FFE9D0", "E8B47A", "C98A4A" }, line = "3A1C08", wide = 3, bevel = 6 })
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(134 + side * 5, 19), V2(134 + side * 12, 23), V2(134 + side * 18, 19) },
					3,
					3,
					{ fill = { "3A1C08" } }
				)
			end
			-- A paw over the nose.
			oval(s, 134, 38, 32, 22, { fill = { "FFFFFF", "F0DCC0" }, line = "3A1C08", wide = 2.6, bevel = 4 })
			for i = -1, 1 do
				stroke(s, { V2(134 + i * 7, 32), V2(134 + i * 7, 39) }, 2, 2, { fill = { "3A1C08" } })
			end
			sparkle(s, 20, -66, 14, "FFFFFF")
		end,
	}

	all.fiveTitle = {
		text = { "FFFFFF", "E3E9FF", "BFD0FF" },
		line = "14104A",
		size = 32,
		room = 160,
		drop = 18,
		paint = function(s)
			S.haze(s, 0, -4, 336, 146, "7A8CFF", 0.7)
			-- Night sky in a cloud-shaped window.
			box(
				s,
				0,
				-8,
				266,
				112,
				40,
				{ fill = { "0E0B3A", "2A2A8A", "6A5CD8" }, line = "14104A", wide = 3.4, bevel = 3 }
			)
			-- Moon in a nightcap.
			oval(s, -86, -34, 50, 50, {
				fill = { "FFFBE0", "FFE27A", "FFB84A" },
				line = "7A4A0E",
				wide = 2.8,
				bevel = 6,
				glow = "FFE27A",
				reach = 12,
			})
			for side = -1, 1, 2 do
				stroke(
					s,
					{ V2(-86 + side * 5, -32), V2(-86 + side * 11, -29), V2(-86 + side * 17, -32) },
					2.6,
					2.6,
					{ fill = { "7A4A0E" } }
				)
				oval(s, -86 + side * 15, -24, 8, 5, { fill = { "FF8A6A" }, alpha = 0.8 })
			end
			oval(s, -86, -21, 6, 7, { fill = { "7A4A0E" } })
			poly(
				s,
				bend({
					V2(-110, -48),
					V2(-94, -70),
					V2(-66, -70),
					V2(-50, -52),
					V2(-62, -58),
					V2(-68, -44),
					V2(-88, -52),
				}, 4, true),
				{ fill = { "8FE0FF", "3F8CF0" }, line = "14104A", wide = 2.6, bevel = 4 }
			)
			oval(s, -50, -49, 12, 12, { fill = { "FFFFFF", "D6E0FF" }, line = "14104A", wide = 2.2 })
			-- Five stars for five minutes. One is nearly out.
			for i = 0, 4 do
				local x = -28 + i * 27
				local y = -46 - sin(i / 4 * pi) * 12
				poly(s, star(x, y, 5, 25, 0.5, i * 9 - 18), {
					fill = if i == 4 then { "8A8CD0", "5A5CB0" } else { "FFFFFF", "FFE75A", "FFB01F" },
					line = "14104A",
					wide = 2.4,
					bevel = 3,
					glow = if i == 4 then nil else "FFE75A",
					reach = 7,
				}, 1)
			end
			-- Bed: two pillows, somebody under the blanket with a tablet on.
			both(
				{ V2(84, 2), V2(116, -4), V2(150, 2), V2(156, 24), V2(148, 48), V2(112, 52), V2(82, 46) },
				function(pillow)
					poly(
						s,
						bend(pillow, 4, true),
						{ fill = { "FFFFFF", "DCE4FF", "B0BCF0" }, line = "14104A", wide = 3, bevel = 7 }
					)
				end
			)
			oval(s, 124, -8, 44, 40, { fill = { "FFF3D6", "FFCF9A" }, line = "14104A", wide = 2.8, bevel = 5 })
			poly(
				s,
				bend({
					V2(100, -8),
					V2(104, -28),
					V2(124, -34),
					V2(146, -26),
					V2(149, -8),
					V2(136, -18),
					V2(122, -14),
					V2(110, -18),
				}, 4, true),
				{ fill = { "5A3A2A", "2E1A14" }, line = "14104A", wide = 2.4, bevel = 3 }
			)
			eyes(s, 124, -5, 9, 13, V2(-2, 3), "14104A")
			stroke(s, { V2(118, 7), V2(124, 9), V2(130, 7) }, 2.2, 2.2, { fill = { "14104A" } })
			plate(s, 20, 214, 50, 20, { "9AA8FF", "5A62E8", "3A35B0" }, "25207A", "14104A")
			-- Stitches along the blanket, and an arm that will not let go of the pencil.
			for i = 0, 8 do
				local x = -88 + i * 22
				stroke(s, { V2(x, 1), V2(x + 9, 1) }, 2, 2, { fill = { "FFFFFF" }, alpha = 0.5 })
			end
			for i = 0, 2 do
				local x, y, w = -132 - i * 9, 4 - i * 20, 9 + i * 3
				stroke(s, {
					V2(x - w / 2, y - w / 2),
					V2(x + w / 2, y - w / 2),
					V2(x - w / 2, y + w / 2),
					V2(x + w / 2, y + w / 2),
				}, 3.4, 3.4, { fill = { "FFFFFF" }, line = "14104A", wide = 1.8 })
			end
			sparkle(s, 96, -54, 16, "FFFFFF")
		end,
	}

	-- Operators only: the coin of the game, cut in two halves, with wings.
	all.operatorTitle = {
		text = { "FFFFFF", "FFF6D6", "FFD75E" },
		line = "1A0F3A",
		size = 34,
		room = 150,
		drop = 15,
		paint = function(s)
			S.haze(s, -70, 0, 210, 150, "FF9A3D", 0.8)
			S.haze(s, 70, 0, 210, 150, "4FA8FF", 0.8)
			local gold = { "FFFBE0", "FFD23F", "D98A1F", "FFC83D" }
			-- Three rows of blades on both sides, warm on the left and cool on the right.
			for side = -1, 1, 2 do
				local tones = if side == -1
					then { { "FFE9B0", "FF9A3D", "E0451F" }, { "FFD08A", "FF6A2B", "B02A1A" } }
					else { { "D6F6FF", "4FA8FF", "1F5FE0" }, { "9CE0FF", "2F7BF0", "1A3FB0" } }
				for i = 5, 0, -1 do
					local a = rad(-66 + i * 21)
					local long = 82 - i * 5
					local root = V2(side * 78, 10)
					local out = V2(side * cos(a), sin(a) * 0.86)
					local across = V2(-out.Y, out.X) * 11
					poly(
						s,
						bend({
							root - across * 0.7,
							root + out * long * 0.6 - across,
							root + out * long,
							root + out * long * 0.6 + across * 0.8,
							root + across * 0.7,
						}, 3, true),
						{
							fill = tones[i % 2 + 1],
							line = "1A0F3A",
							wide = 2.8,
							bevel = 5,
							glow = tones[1][2],
							reach = 6,
						},
						1
					)
				end
			end
			-- The coin.
			oval(
				s,
				0,
				-26,
				96,
				92,
				{ fill = gold, line = "4A2408", wide = 3.4, bevel = 7, glow = "FFE27A", reach = 12 }
			)
			for side = -1, 1, 2 do
				local half = { V2(side * 1.5, -62) }
				for i = 0, 20 do
					local a = i / 20 * pi
					table.insert(half, V2(side * (1.5 + sin(a) * 36), -26 - cos(a) * 36))
				end
				poly(s, half, {
					fill = if side == -1 then { "FFC07A", "FF7A2B", "D9401F" } else { "9CDCFF", "3A8CF5", "1F55D0" },
					line = "4A2408",
					wide = 2.4,
					bevel = 5,
				})
			end
			-- Crown on top of the coin.
			poly(s, {
				V2(-32, -46),
				V2(-38, -68),
				V2(-18, -60),
				V2(0, -73),
				V2(18, -60),
				V2(38, -68),
				V2(32, -46),
			}, { fill = gold, line = "4A2408", wide = 3, bevel = 5, glow = "FFF08A", reach = 8 }, 1)
			for i, p in ipairs({ V2(-38, -68), V2(0, -71), V2(38, -68) }) do
				oval(
					s,
					p.X,
					p.Y + 1,
					9,
					9,
					{ fill = { "FFFFFF", ({ "FF7A2B", "FF5FC4", "3A8CF5" })[i] }, line = "4A2408", wide = 2 }
				)
			end
			for i, x in ipairs({ -17, 0, 17 }) do
				oval(
					s,
					x,
					-51,
					9,
					8,
					{ fill = { "FFFFFF", ({ "FF5A2B", "FF5FC4", "2F7BF0" })[i] }, line = "4A2408", wide = 1.8 }
				)
			end
			-- Plate of black glass with a gold rim and a rainbow line.
			box(s, 0, 25, 206, 56, 14, { fill = { "6A3A08" }, line = "1A0F3A", wide = 3.2 })
			box(s, 0, 19, 206, 56, 14, { fill = gold, line = "1A0F3A", wide = 3.2, bevel = 5 })
			box(
				s,
				0,
				19,
				190,
				42,
				9,
				{ fill = { "4A3A9A", "1E1650", "120C34" }, line = "4A2408", wide = 2.2, gloss = 0.2 }
			)
			for i, tone in ipairs({ "FF4D6A", "FF9A1F", "FFD02E", "2FD08A", "3FA8FF", "A05CFF" }) do
				local x = -90 + (i - 1) * 30
				stroke(s, { V2(x + 2, 36.5), V2(x + 28, 36.5) }, 3.4, 3.4, { fill = { tone } })
			end
			for side = -1, 1, 2 do
				poly(s, star(side * 103, 19, 4, 34, 0.42), {
					fill = { "FFFFFF", "FFE27A", "FFB01F" },
					line = "1A0F3A",
					wide = 2.4,
					bevel = 3,
					glow = "FFF08A",
					reach = 8,
				}, 1)
			end
			-- A pointer that has already clicked.
			poly(s, {
				V2(56, 36),
				V2(56, 68),
				V2(64, 61),
				V2(70, 74),
				V2(77, 71),
				V2(71, 58),
				V2(81, 57),
			}, { fill = { "FFFFFF", "E3E9FF" }, line = "1A0F3A", wide = 2.8 }, 1)
			sparkle(s, -120, -58, 22, "FFFFFF")
			sparkle(s, 120, -58, 22, "FFFFFF")
			sparkle(s, -22, -28, 14, "FFFFFF")
		end,
	}

	return all
end
