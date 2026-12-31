--!strict
-- The showiest costumes, wings and auras. Plain parts only, on the kit that Wardrobe hands over.
-- Front is -Z. Offsets are studs on a classic body, measured from the chest or the head.
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local ink, gold = "2B2845", "FFC845"
local crayons = { "FF5A5F", "FF9A3D", "FFD23F", "4FD08A", "3FB8FF", "7C6BFF", "FF6FB5" }

local Show = {}

local function angles(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

-- A flat triangle from two wedges.
local function tri(kit: any, name: string, a: Vector3, b: Vector3, c: Vector3, thick: number, hex: string, mat: any)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local tall = math.abs(ab:Dot(up))
	local first = CFrame.fromMatrix((a + b) / 2, right, up, back)
	local second = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	kit.wedge(name, V(thick, tall, math.abs(ab:Dot(back))), first, hex, mat)
	kit.wedge(name, V(thick, tall, math.abs(ac:Dot(back))), second, hex, mat)
end

-- A long kite: sharp at both ends, widest at `belly` of its length. Grows along +Y of `at`.
local function shard(
	kit: any,
	at: CFrame,
	long: number,
	wide: number,
	belly: number,
	low: string,
	high: string,
	mat: any
)
	local left, right = at * V(-wide / 2, long * belly, 0), at * V(wide / 2, long * belly, 0)
	tri(kit, "Shard", at.Position, left, right, wide * 0.3, low, mat)
	tri(kit, "Shard", at * V(0, long, 0), left, right, wide * 0.3, high, mat)
end

-- A frame at `spot` whose +Y points along `way`.
local function aim(spot: Vector3, way: Vector3): CFrame
	local up = way.Unit
	local side = up:Cross(if math.abs(up.Z) > 0.9 then V(0, 1, 0) else V(0, 0, 1)).Unit
	return CFrame.fromMatrix(spot, side, up, side:Cross(up))
end

-- A straight bar between two points.
local function bar(kit: any, name: string, a: Vector3, b: Vector3, wide: number, hex: string, mat: any)
	kit.disc(name, wide, (b - a).Magnitude, aim((a + b) / 2, b - a), hex, mat)
end

local function star(kit: any, at: CFrame, wide: number, hex: string)
	kit.block("Star", V(wide, wide, wide * 0.3), at * angles(0, 0, 45), hex, Material.Neon)
	kit.block("Star", V(wide * 0.3, wide * 2, wide * 0.24), at, hex, Material.Neon)
	kit.block("Star", V(wide * 2, wide * 0.3, wide * 0.24), at, hex, Material.Neon)
end

-- Milky way -----------------------------------------------------------------------------------------

local function galaxyOutfit(head: any, torso: any, rig: any, cuffs: any)
	-- A night-sky beret with a moon on it.
	local tilt = C(-0.1, 0.66, 0.02) * angles(4, 0, 12)
	head.disc("Band", 1.4, 0.2, tilt, "7CF3FF", Material.Neon)
	head.blob("Beret", V(2.3, 0.8, 2.2), tilt * C(0.12, 0.3, 0), "2C1C78")
	head.blob("Beret", V(1.6, 0.6, 1.5), tilt * C(0.2, 0.52, 0), "5A34C8")
	star(head, tilt * C(0.62, 0.34, -0.98) * angles(0, -24, 0), 0.24, "FFE27A")
	for i = 0, 6 do
		local a = rad(-100 + i * 33)
		local spot = C(0.02 + math.cos(a) * 0.34, 1.55 + math.sin(a) * 0.34, 0)
		local thick = 0.13 + 0.15 * math.sin(i / 6 * math.pi)
		head.ball("Moon", thick * 1.35, spot, "FFE9A0", Material.Neon)
	end
	-- Planets circle the hat.
	local orbit = head.hinge(C(0, 0.95, 0), "orbit", 1)
	local tones = { "FF7AD9", "7CF3FF", "FFD75E", "A98BFF" }
	for i = 0, 11 do
		local at = C(0, 0.95, 0) * angles(14, i * 30, 0) * C(0, 0, -1.7)
		if i % 3 == 0 then
			orbit.ball("Planet", 0.36, at, tones[i / 3 + 1], Material.Neon)
		else
			orbit.ball("Dust", 0.12, at, "FFFFFF", Material.Neon)
		end
	end
	orbit.disc("PlanetRing", 0.66, 0.05, C(0, 0.95, 0) * angles(14, 0, 0) * C(0, 0, -1.7) * angles(24, 0, 10), "FFFFFF")

	-- Coat with a tall collar and a star on the chest.
	torso.block("Coat", V(2.1, 1.75, 1.1), C(0, -0.04, 0), "241868")
	torso.block("CoatLine", V(0.1, 1.76, 1.14), C(0, -0.04, 0), "7CF3FF", Material.Neon)
	torso.block("Belt", V(2.16, 0.22, 1.16), C(0, -0.76, 0), "FFC845", Material.Metal)
	star(torso, C(0, 0.2, -0.64), 0.4, "FFE27A")
	for side = -1, 1, 2 do
		torso.block("Lapel", V(0.5, 1.2, 0.1), C(side * 0.52, 0.2, -0.57) * angles(0, 0, side * 16), "6A3DE0")
		torso.blob("Epaulette", V(1.15, 0.5, 1.25), C(side * 1.18, 0.84, 0), "FFC845", Material.Metal)
		torso.blob("Epaulette", V(0.9, 0.42, 1), C(side * 1.2, 1.02, 0), "6A3DE0")
		torso.block("Collar", V(0.16, 0.9, 1), C(side * 0.86, 1.18, 0.26) * angles(0, side * 14, side * -16), "6A3DE0")
		torso.block(
			"CollarEdge",
			V(0.2, 0.1, 1.02),
			C(side * 0.98, 1.62, 0.26) * angles(0, side * 14, side * -16),
			"FF7AD9",
			Material.Neon
		)
	end
	torso.block("Collar", V(1.7, 0.9, 0.14), C(0, 1.18, 0.7) * angles(14, 0, 0), "6A3DE0")
	-- The cape widens in five bands from midnight to pink.
	local cape = torso.hinge(C(0, 0.8, 0.62), "sway", 1)
	local sky = { "1C1257", "33208F", "5A34C8", "A247DB", "FF7AD9" }
	for i, hex in ipairs(sky) do
		local y = 0.62 - (i - 1) * 0.68
		local wide = 1.9 + (i - 1) * 0.22
		cape.block(
			"Cape",
			V(wide, 0.74, 0.1),
			C(0, y, 0.68 + i * 0.13) * angles(-11, 0, 0),
			hex,
			if i == 5 then Material.Neon else nil
		)
	end
	for i, spot in ipairs({
		{ -0.5, 0.3 },
		{ 0.55, 0.05 },
		{ -0.75, -0.6 },
		{ 0.2, -0.75 },
		{ 0.95, -1.1 },
		{ -0.3, -1.4 },
	}) do
		local deep = 0.96 - spot[2] * 0.2
		star(cape, C(spot[1], spot[2], deep), 0.09 + i % 3 * 0.04, if i % 2 == 0 then "FFFFFF" else "FFE27A")
	end
	cuffs(rig, "7CF3FF", Material.Neon)
end

local function galaxyWings(back: any)
	back.disc("Core", 0.9, 0.3, C(0, 0.4, 0.3) * angles(90, 0, 0), "FFC845", Material.Metal)
	back.ball("Core", 0.6, C(0, 0.4, 0.42), "7CF3FF", Material.Neon)
	-- Three rows: long midnight feathers, pink ones over them and a cyan row at the shoulder.
	local rows = {
		{ n = 8, long = 4.1, wide = 0.86, low = "2C1C78", high = "8A46FF", deep = 0.18 },
		{ n = 6, long = 2.5, wide = 0.66, low = "7A2BD0", high = "FF6FD8", deep = 0.46 },
		{ n = 4, long = 1.35, wide = 0.52, low = "2F7DE8", high = "8FF6FF", deep = 0.72 },
	}
	for side = -1, 1, 2 do
		local wing = back.hinge(C(side * 0.24, 0.4, 0.3), "flap", side)
		bar(wing, "Arm", V(side * 0.2, 0.4, 0.4), V(side * 1.75, 1.75, 0.6), 0.3, "FFC845", Material.Metal)
		for line, row in ipairs(rows) do
			for i = 0, row.n - 1 do
				local down = i / (row.n - 1)
				local long = row.long * (1 - down * 0.52)
				local out = 1 - down
				local root = C(side * (0.35 + out * 1.4), 0.5 + out * 1.25, 0.56 - i * 0.012)
				local at = root * angles(0, side * 12, side * -(22 + down * 118))
				wing.blob("Feather", V(row.wide, long, row.deep), at * C(0, long * 0.46, 0), row.low)
				wing.blob(
					"Feather",
					V(row.wide * 0.64, long * 0.8, row.deep + 0.07),
					at * C(0, long * 0.54, 0),
					row.high,
					Material.Neon
				)
				if line == 1 then
					local tone = if i % 2 == 0 then "FFE27A" else "FFFFFF"
					wing.block(
						"Tip",
						V(0.24, 0.24, 0.1),
						at * C(0, long + 0.1, 0) * angles(0, 0, 45),
						tone,
						Material.Neon
					)
				end
			end
		end
	end
end

-- Paint dragon --------------------------------------------------------------------------------------

local function dragonOutfit(head: any, torso: any, rig: any, cuffs: any)
	local red, dark, belly = "F0404F", "B3223F", "FFD98A"
	-- The hood is a dragon's head with its jaw above the wearer's eyes.
	head.block("Hood", V(1.9, 0.6, 1.9), C(0, 0.92, 0.12), red)
	head.block("Hood", V(1.86, 1.9, 0.36), C(0, 0.04, 0.96), red)
	for side = -1, 1, 2 do
		head.block("Hood", V(0.3, 1.7, 1.66), C(side * 0.82, 0, 0.2), red)
		head.block("Cheek", V(0.24, 0.8, 0.7), C(side * 0.96, -0.3, 0.1), dark)
		-- Horns bend back in three steps.
		local horn = C(side * 0.62, 1.26, 0.3) * angles(24, 0, side * -22)
		head.disc("Horn", 0.44, 0.55, horn * C(0, 0.2, 0), gold, Material.Metal)
		horn = horn * C(0, 0.45, 0) * angles(24, 0, side * -8)
		head.disc("Horn", 0.34, 0.55, horn * C(0, 0.22, 0), "FFE08A", Material.Metal)
		horn = horn * C(0, 0.46, 0) * angles(26, 0, side * 10)
		head.blob("Horn", V(0.26, 0.8, 0.26), horn * C(0, 0.24, 0), "FFF4C8", Material.Neon)
		-- Eyes, brows and nostrils.
		head.blob("Eye", V(0.44, 0.44, 0.2), C(side * 0.5, 1.12, -0.86), "FFF27A", Material.Neon)
		head.block("Pupil", V(0.1, 0.36, 0.1), C(side * 0.48, 1.12, -0.97), ink)
		head.block("Brow", V(0.62, 0.18, 0.26), C(side * 0.52, 1.36, -0.86) * angles(0, 0, side * 20), dark)
		head.blob("Nostril", V(0.2, 0.16, 0.12), C(side * 0.24, 0.94, -1.5), ink)
		-- Ear fins.
		for i = 0, 2 do
			local fin = V(side * 0.95, 0.5 - i * 0.34, 0.2)
			local tip = V(side * (1.75 - i * 0.2), 0.95 - i * 0.55, 0.7)
			tri(head, "Fin", fin, fin + V(0, -0.36, 0.2), tip, 0.1, crayons[i * 2 + 1], Material.Neon)
		end
		for i = 0, 2 do
			head.wedge(
				"Tooth",
				V(0.12, 0.26, 0.16),
				C(side * (0.22 + i * 0.24), 0.52, -1.3 + i * 0.2) * angles(180, 0, 0),
				"FFFFFF"
			)
		end
	end
	head.block("Snout", V(1.2, 0.42, 0.86), C(0, 0.8, -1.08), red)
	head.blob("Snout", V(1.16, 0.5, 0.6), C(0, 0.94, -1.26), red)
	-- Suit with a scaled belly.
	torso.block("Suit", V(2.1, 2.02, 1.1), C(0, -0.16, 0), red)
	for i = 0, 4 do
		torso.block(
			"Belly",
			V(1.3 - math.abs(i - 2) * 0.12, 0.34, 0.12),
			C(0, 0.56 - i * 0.38, -0.58) * angles(8, 0, 0),
			if i % 2 == 0 then belly else "FFC163"
		)
	end
	for side = -1, 1, 2 do
		torso.blob("Pauldron", V(1.3, 0.7, 1.36), C(side * 1.26, 0.78, 0), dark)
		torso.disc("PauldronRim", 1.2, 0.1, C(side * 1.26, 0.72, 0), gold, Material.Metal)
		for i = 0, 2 do
			local spike = C(side * (0.92 + i * 0.36), 1 - i * 0.1, 0) * angles(0, 0, side * -(4 + i * 24))
			torso.blob("Spike", V(0.26, 0.86 - i * 0.1, 0.26), spike * C(0, 0.26, 0), crayons[i + 2], Material.Neon)
		end
	end
	-- A paint-coloured mane runs from the crown to the tip of the tail.
	for i = 0, 4 do
		local at = C(0, 1.26 - i * 0.42, if i == 0 then 0.5 else 1.1) * angles(38 + i * 11, 0, 0)
		head.blob("Mane", V(0.24, 1, 0.46), at * C(0, 0.24, 0), crayons[i + 1], Material.Neon)
	end
	local tail = torso.hinge(C(0, -1, 0.5), "wag", 1)
	local last = V(0, -1, 0.6)
	for i = 1, 8 do
		local along = i / 8
		local spot = V(math.sin(along * 3.4) * 0.5, -1 - math.sin(along * 2.6) * 0.95, 0.6 + i * 0.4)
		local wide = 0.95 - i * 0.07
		tail.blob("Tail", V(wide, 0.72, wide), aim(spot, spot - last), if i % 2 == 0 then dark else red)
		local fin = C(spot) * angles(30, 0, 0) * C(0, wide * 0.55, 0)
		tail.blob("Fin", V(0.16, 0.56, 0.3), fin, crayons[(i - 1) % 7 + 1], Material.Neon)
		last = spot
	end
	-- The tail ends in a wet brush.
	local tip = aim(last, V(-0.2, 0.7, 0.7))
	tail.disc("Ferrule", 0.44, 0.34, tip * C(0, 0.24, 0), gold, Material.Metal)
	tail.blob("Brush", V(0.7, 1.3, 0.7), tip * C(0, 0.9, 0), "FFB03D", Material.Neon)
	cuffs(rig, gold, Material.Metal)
end

local function dragonWings(back: any)
	for side = -1, 1, 2 do
		local wing = back.hinge(C(side * 0.24, 0.4, 0.3), "flap", side)
		local function at(x: number, y: number, z: number): Vector3
			return V(side * x, y, z)
		end
		local root, elbow, wrist = at(0.3, 0.45, 0.3), at(1.3, 2, 0.75), at(2.7, 3.35, 0.9)
		bar(wing, "Bone", root, elbow, 0.36, "B3223F")
		bar(wing, "Bone", elbow, wrist, 0.3, "B3223F")
		wing.ball("Joint", 0.46, C(elbow), gold, Material.Metal)
		wing.ball("Joint", 0.5, C(wrist), gold, Material.Metal)
		shard(wing, aim(wrist, at(0.1, 1, 0.1)), 1, 0.36, 0.25, gold, "FFF4C8", Material.Metal)
		-- Finger bones. Each skin between two of them is a different paint.
		local tips = {
			at(5.7, 4.2, 1.3),
			at(6, 2.3, 1.4),
			at(5.3, 0.6, 1.4),
			at(3.95, -0.75, 1.25),
			at(2.4, -1.5, 1),
			at(0.85, -1.25, 0.6),
		}
		for i, tip in ipairs(tips) do
			local from = if i < 5 then wrist elseif i == 5 then elbow else root
			bar(wing, "Finger", from, tip, 0.15, "B3223F")
			wing.ball("Claw", 0.26, C(tip), gold, Material.Neon)
			local nextTip = tips[i + 1]
			if nextTip then
				-- The hem curves in between two fingers.
				local hem = (tip + nextTip) / 2 + (from - (tip + nextTip) / 2) * 0.2
				local hex = crayons[i]
				local nextFrom = if i < 4 then wrist elseif i == 4 then elbow else root
				tri(wing, "Skin", from, tip, hem, 0.09, hex, Material.Neon)
				tri(wing, "Skin", nextFrom, hem, nextTip, 0.09, hex, Material.Neon)
				if from ~= nextFrom then
					tri(wing, "Skin", from, nextFrom, hem, 0.09, hex, Material.Neon)
				end
				-- Paint drips off the hem.
				wing.blob("Drip", V(0.24, 0.62, 0.16), C(hem - V(0, 0.2, 0)), hex, Material.Neon)
				wing.ball("Drip", 0.17, C(hem - V(0, 0.72 + i % 2 * 0.2, 0)), hex, Material.Neon)
			end
		end
	end
end

-- Crystal prism -------------------------------------------------------------------------------------

local ice = { "7CE7FF", "6FA8FF", "A98BFF", "FF8FE0", "B6F7FF" }

local function crystalOutfit(head: any, torso: any, rig: any, cuffs: any)
	-- Hair of glass locks under a floating crown.
	head.blob("Hair", V(1.62, 1.1, 1.62), C(0, 0.42, 0.12), "A9D8FF")
	head.block("Hair", V(1.5, 1.5, 0.3), C(0, -0.2, 0.72), "93C4F5")
	for side = -1, 1, 2 do
		shard(head, C(side * 0.74, 0.5, -0.3) * angles(180, 0, side * -4), 1.7, 0.44, 0.4, "A9D8FF", "F29AE4", nil)
		shard(head, C(side * 0.4, 0.82, -0.7) * angles(180, 0, side * 34), 0.56, 0.42, 0.4, "BFE4FF", "A9D8FF", nil)
	end
	local crown = head.hinge(C(0, 1.1, 0), "spin", 1)
	for i = 0, 7 do
		local big = i % 2 == 0
		local at = C(0, 1.08, 0) * angles(0, i * 45, 0) * C(0, 0, -0.82) * angles(-14, 0, 0)
		shard(
			crown,
			at,
			if big then 1.2 else 0.7,
			if big then 0.46 else 0.32,
			0.35,
			ice[i % 5 + 1],
			"E9FBFF",
			Material.Neon
		)
	end
	torso.block("Armour", V(2.08, 1.72, 1.08), C(0, -0.04, 0), "CFDDFF")
	torso.block("Belt", V(2.14, 0.24, 1.14), C(0, -0.74, 0), "FF8FE0", Material.Neon)
	shard(torso, C(0, 0.72, -0.62) * angles(180, 0, 0), 1.3, 0.7, 0.3, "8FDCFF", "FF9AE6", Material.Neon)
	for side = -1, 1, 2 do
		tri(
			torso,
			"Plate",
			V(side * 0.12, 0.8, -0.57),
			V(side * 1, 0.8, -0.57),
			V(side * 0.7, -0.1, -0.6),
			0.1,
			"D7E6FF",
			Material.Metal
		)
		for i = 0, 2 do
			local at = C(side * (0.9 + i * 0.2), 0.8, 0.1 - i % 2 * 0.3)
				* angles(i % 2 * 18 - 6, 0, side * -(8 + i * 21))
			shard(
				torso,
				at,
				1.35 - i * 0.16,
				0.46,
				0.35,
				ice[i + 2],
				if i == 1 then "F3FCFF" else ice[i + 1],
				Material.Neon
			)
		end
	end
	-- A skirt of blades, open at the front.
	for i = 0, 6 do
		local a = 54 + i * 42
		local at = C(0, -0.76, 0) * angles(0, a, 0) * C(0, 0, -1.2) * angles(0, 0, 180) * angles(16, 0, 0)
		shard(
			torso,
			at,
			1.7,
			0.84,
			0.45,
			ice[i % 4 + 1],
			ice[(i + 1) % 4 + 1],
			if i % 2 == 0 then Material.Neon else nil
		)
	end
	cuffs(rig, "8E6CF0", Material.Metal)
end

local function crystalWings(back: any)
	shard(back, C(0, -0.7, 0.5), 2.2, 0.8, 0.5, "8FDCFF", "FF9AE6", Material.Neon)
	for side = -1, 1, 2 do
		local wing = back.hinge(C(side * 0.24, 0.4, 0.3), "flap", side)
		for i = 0, 5 do
			local long = ({ 4.4, 4.2, 3.6, 2.9, 2.3, 1.8 })[i + 1]
			local out = 1 - i / 5
			local at = C(side * (0.7 + out * 0.9), 0.4 + out * 0.9, 0.55) * angles(0, side * 14, side * -(24 + i * 22))
			-- Each blade glows at the edge of a clear sheet of colour.
			shard(wing, at, long, 0.95 - i * 0.06, 0.6, ice[i % 4 + 1], ice[(i + 1) % 4 + 1], Material.Neon)
			wing.blob("Core", V(0.16, long * 0.7, 0.4), at * C(0, long * 0.52, 0), "F3FCFF", Material.Neon)
			-- A sliver floats beyond each blade.
			wing.block(
				"Sliver",
				V(0.24, 0.24, 0.1),
				at * C(0, long + 0.3, 0) * angles(0, 0, 45),
				ice[(i + 2) % 4 + 1],
				Material.Neon
			)
		end
	end
end

-- Auras ---------------------------------------------------------------------------------------------

-- Coloured pencils circle the wearer like guardian swords.
local function pencilAura(torso: any)
	local ring = torso.hinge(C(0, 0, 0), "orbit", 1)
	for i = 0, 6 do
		local at = C(0, 0.1, 0) * angles(0, i * 360 / 7, 0) * C(0, math.sin(i * 1.8) * 0.3, -2.9) * angles(0, 0, 14)
		local hex = crayons[i + 1]
		ring.disc("Pencil", 0.4, 1.7, at, hex, Material.Neon)
		ring.disc("Band", 0.44, 0.16, at * C(0, 0.86, 0), "FFF4DA", Material.Metal)
		ring.ball("Eraser", 0.4, at * C(0, 1, 0), "FF9FC0")
		ring.disc("Wood", 0.34, 0.18, at * C(0, -0.93, 0), "F6D7A4")
		ring.disc("Wood", 0.22, 0.18, at * C(0, -1.1, 0), "F6D7A4")
		ring.disc("Lead", 0.11, 0.2, at * C(0, -1.28, 0), hex, Material.Neon)
	end
end

-- Three tilted loops of wet paint whirl around the body, clear of the face.
local function swirlAura(torso: any)
	for loop = 0, 2 do
		local ring = torso.hinge(C(0, 0, 0), "orbit", if loop == 1 then -1.5 else 1.5)
		local reach = 2.1 + loop * 0.45
		for i = 0, 12 do
			-- Each loop starts as a fat blob and thins out to a tail of drops.
			local wide = 0.95 - i * 0.062
			local turn = if loop == 1 then -i else i
			local at = C(0, 0.1 - loop * 1.15, 0) * angles(if loop == 1 then -12 else 12, loop * 120, 0)
			at = at * angles(0, turn * 21, 0) * C(0, 0, -reach)
			local long = if i < 9 then reach * 0.52 else wide * 1.2
			local hex = crayons[(loop * 2 + i // 5) % 7 + 1]
			ring.blob("Paint", V(long, wide * 0.62, wide * 0.5), at, hex, Material.Neon)
		end
	end
end

-- A rainbow disc behind the head and shoulders, with rays that turn.
local function haloAura(torso: any)
	local centre = C(0, 1.1, 1.15)
	for band = 0, 3 do
		local reach = 2.35 - band * 0.27
		for i = 0, 15 do
			local at = centre * angles(0, 0, i * 22.5) * C(0, reach, band * 0.02)
			torso.block(
				"Halo",
				V(reach * 0.42, 0.27, 0.1),
				at,
				({ "FF5A7A", "FFC23D", "4FE0A8", "5AA9FF" })[band + 1],
				Material.Neon
			)
		end
	end
	local rays = torso.hinge(centre, "roll", 1)
	for i = 0, 11 do
		local big = i % 2 == 0
		local at = centre * angles(0, 0, i * 30) * C(0, 2.62, 0)
		shard(rays, at, if big then 1.05 else 0.62, 0.36, 0.3, "FFC845", "FFF4C8", Material.Neon)
	end
end

-- The funny ones --------------------------------------------------------------------------------------

local function eyes(kit: any, at: CFrame, gap: number, wide: number)
	for side = -1, 1, 2 do
		kit.blob("Eye", V(wide, wide * 1.1, wide * 0.6), at * C(side * gap, 0, 0), "FFFFFF")
		kit.blob("Pupil", V(wide * 0.5, wide * 0.6, wide * 0.3), at * C(side * gap * 0.9, 0, -wide * 0.24), ink)
	end
end

local function brush(kit: any, at: CFrame, long: number, wide: number, wood: string, paint: string)
	kit.disc("Handle", wide * 0.5, long * 0.66, at * C(0, long * 0.33, 0), wood)
	kit.disc("Ferrule", wide * 0.8, long * 0.12, at * C(0, long * 0.7, 0), gold, Material.Metal)
	kit.blob("Tip", V(wide, long * 0.28, wide), at * C(0, long * 0.88, 0), paint, Material.Neon)
end

local function duckling(kit: any, at: CFrame, size: number, hex: string)
	kit.blob("Duck", V(0.72, 0.56, 0.9) * size, at * C(0, 0.3 * size, 0), hex)
	kit.ball("Duck", 0.56 * size, at * C(0, 0.78 * size, -0.2 * size), hex)
	kit.block("Bill", V(0.3, 0.1, 0.26) * size, at * C(0, 0.72 * size, -0.54 * size), "FF8A1F")
end

local function duckOutfit(head: any, torso: any)
	head.blob("Hood", V(2.3, 1.7, 1.9), C(0, 0.9, 0.3), "FFD21F")
	head.blob("Hood", V(2.2, 2.2, 1.3), C(0, 0.1, 0.62), "FFD21F")
	head.blob("Bill", V(1.5, 0.3, 1.5), C(0, 0.78, -1.2), "FF8A1F")
	eyes(head, C(0, 1.4, -0.6), 0.5, 0.55)
	head.blob("Beret", V(1.5, 0.45, 1.4), C(0.3, 1.8, 0.2) * angles(0, 0, -14), "FF4D5E")
	torso.blob("Belly", V(2.5, 2.5, 1.9), C(0, -0.1, 0), "FFD21F")
	for i = 0, 11 do
		local a = rad(i * 30)
		local hex = if i % 2 == 0 then "FFFFFF" else "FF4D6A"
		torso.ball("Float", 0.86, C(math.sin(a) * 1.5, -0.62, -math.cos(a) * 1.25), hex)
	end
	duckling(torso, C(0, -0.5, -1.7), 0.92, "FFE04A")
end

local function octopusOutfit(head: any, torso: any)
	head.blob("Mantle", V(2.8, 2.7, 2.7), C(0, 1.7, 0.2), "D03FA8")
	eyes(head, C(0, 1.3, -0.98), 0.52, 0.72)
	head.blob("Beret", V(1.7, 0.5, 1.6), C(-0.5, 2.9, 0.3) * angles(0, 0, 22), "3F3BD0")
	for side = -1, 1, 2 do
		head.blob("Moustache", V(1, 0.24, 0.24), C(side * 0.5, 0.74, -1.12) * angles(0, 0, side * 14), ink)
		head.blob("Arm", V(0.5, 1.9, 0.5), C(side * 1, -0.2, 0.2), "FF7AB8")
	end
	for i = 0, 2 do
		torso.block("Stripe", V(2.1, 0.26, 1.1), C(0, 0.6 - i * 0.52, 0), "FFF6E6")
	end
	for i = 0, 7 do
		local a = rad(22.5 + i * 45)
		local out = V(math.sin(a), 0, -math.cos(a))
		bar(torso, "Tentacle", out * 0.8 + V(0, -0.7, 0), out * 1.6 + V(0, -2.4, 0), 0.6, "D03FA8")
		torso.ball("Curl", 0.6, C(out * 1.9 + V(0, -2.5, 0)), "FF9AD0")
	end
end

local function dessertOutfit(head: any, torso: any)
	head.blob("Scoop", V(2.3, 1.8, 2.2), C(0, 0.95, 0.12), "FFB0D0")
	eyes(head, C(0, 1, -0.92), 0.36, 0.26)
	for i = 0, 3 do
		head.disc("Cone", 1.5 - i * 0.38, 0.46, C(0.16 + i * 0.1, 1.8 + i * 0.44, 0.14) * angles(0, 0, -14), "F2B05A")
	end
	head.ball("Cherry", 0.54, C(-0.72, 1.62, -0.42), "FF3F55")
	torso.block("Bodice", V(2.06, 1.7, 1.08), C(0, 0, 0), "FF5F9A")
	for i, hex in ipairs({ "FF7FB0", "FFE3B8", "7FDCC0" }) do
		local wide = 1.7 + i * 0.75
		torso.disc("Cake", wide, 0.6, C(0, -0.5 - i * 0.58, 0), hex)
		torso.disc("Icing", wide + 0.14, 0.18, C(0, -0.24 - i * 0.58, 0), "FFF0F4")
	end
end

local function brushArms(back: any)
	local tones = { "FF3F6A", "FFC21F", "3FD27F", "2F9CFF", "FF7AC4", "9A5CFF" }
	for side = -1, 1, 2 do
		for i = 0, 2 do
			local root = V(side * 0.3, 0.4 - i * 0.4, 0.4)
			local elbow = V(side * 2.1, 0.7 - i * 0.9, 1)
			local tip = V(side * 2.7, 2.6 - i * 1.6, 0.6)
			bar(back, "Tentacle", root, elbow, 0.6, "8A2BC0")
			bar(back, "Tentacle", elbow, tip, 0.46, "F0509E")
			brush(back, C(tip) * angles(0, 0, side * -14), 2.2, 0.5, "7CC4FF", tones[i * 2 + (side + 3) // 2])
		end
	end
end

local function candyWings(back: any)
	for side = -1, 1, 2 do
		local wing = back.hinge(C(side * 0.2, 0.1, 0.35), "flap", side)
		for i, hex in ipairs({ "FF4D6A", "FF9A2E", "2FC98A", "2F9CFF", "9A5CFF" }) do
			local a = rad(86 - i * 24)
			local long = 5 - i * 0.4
			local tip = V(side * math.cos(a) * long, 0.1 + math.sin(a) * long, 0.5)
			bar(wing, "Stick", V(side * 0.25, 0.1, 0.42), tip, 0.15, "FFFFFF")
			wing.disc("Candy", 1.7 - i * 0.1, 0.3, C(tip) * angles(90, 0, 0), hex)
			wing.disc("Candy", 1 - i * 0.06, 0.36, C(tip) * angles(90, 0, 0), "FFFFFF")
			wing.disc("Candy", 0.5, 0.42, C(tip) * angles(90, 0, 0), hex)
		end
	end
end

local function brushTail(back: any)
	back.disc("Jar", 1.1, 1.3, C(0, -0.75, 0.45), "2FA8C9")
	for i = -5, 5 do
		local at = C(0, -0.4, 0.62) * angles(14, 0, i * -17.5)
		brush(back, at, 5.3 - math.abs(i) * 0.2, 0.8, "1FA8A0", crayons[(i + 5) % 7 + 1])
		back.blob("Eye", V(0.8, 1, 0.2), at * C(0, 2.8, -0.2), "4FF0C8")
		back.blob("Pupil", V(0.4, 0.5, 0.2), at * C(0, 2.85, -0.28), ink)
	end
end

local function duckParade(torso: any)
	local line = torso.hinge(C(0, 0, 0), "orbit", 0.55)
	for i = 0, 6 do
		local at = angles(0, 150 - i * 45, 0) * C(0, -2.95, -3) * angles(0, 90, 0)
		duckling(line, at, if i == 0 then 1.7 else 1.2, if i % 3 == 2 then "FF9AC4" else "FFD62E")
		line.ball("Paint", 0.36, at * C(0, if i == 0 then 1.9 else 1.36, -0.25), crayons[i + 1], Material.Neon)
	end
end

local function rainCloud(torso: any)
	local at = C(0, 4.05, 0.5)
	for _, puff in ipairs({ { 0, 0.2, 1.9 }, { 1, 0, 1.5 }, { -1, 0, 1.5 }, { 1.7, -0.2, 1 }, { -1.7, -0.2, 1 } }) do
		torso.ball("Cloud", puff[3], at * C(puff[1], puff[2], 0), "A8BCE8")
	end
	eyes(torso, at * C(0, 0.14, -0.88), 0.42, 0.44)
	local rain = torso.hinge(C(0, 0, 0), "orbit", -0.7)
	for i = 0, 13 do
		local a = i * 2.4
		local spot = C(math.sin(a) * 2.1, 2 - i * 0.34, -math.cos(a) * 2.1)
		rain.blob("Drop", V(0.24, 0.6, 0.24), spot, crayons[i % 7 + 1], Material.Neon)
	end
	torso.disc("Puddle", 4.8, 0.08, C(0, -2.92, 0), "3FB8FF")
end

local function doodleAura(torso: any)
	local dance = torso.hinge(C(0, 0, 0), "orbit", 0.8)
	for i, hex in ipairs({ "FFC21F", "FF8A2B", "F02F5F", "5FB4FF", "1FB57A", "7A4CF0" }) do
		local at = angles(0, i * 60, 0) * C(0, 0.35 + math.sin(i * 2.4) * 0.6, -2.95)
		dance.disc("Sticker", 1.7, 0.1, at * angles(90, 0, 0), "FFFFFF")
		dance.disc("Doodle", 1.4, 0.2, at * angles(90, 0, 0), hex)
		for side = -1, 1, 2 do
			dance.ball("Eye", 0.24, at * C(side * 0.24, 0.12, 0), ink)
			bar(dance, "Leg", at * V(side * 0.24, -0.7, 0), at * V(side * 0.32, -1.4, 0), 0.12, ink)
		end
	end
end

Show.outfits = {
	galaxy = galaxyOutfit,
	dragon = dragonOutfit,
	crystal = crystalOutfit,
	duck = duckOutfit,
	octopus = octopusOutfit,
	dessert = dessertOutfit,
} :: { [string]: any }
Show.gear = {
	galaxyWings = galaxyWings,
	dragonWings = dragonWings,
	crystalWings = crystalWings,
	brushArms = brushArms,
	candyWings = candyWings,
	brushTail = brushTail,
} :: { [string]: any }
Show.auras = {
	pencilAura = pencilAura,
	swirlAura = swirlAura,
	haloAura = haloAura,
	duckParade = duckParade,
	rainCloud = rainCloud,
	doodleAura = doodleAura,
} :: { [string]: any }
Show.paints = {
	galaxy = { arm = "33208F", leg = "1C1257", hip = "1C1257", foot = "FFC845", torso = "241868" },
	dragon = { arm = "F0404F", leg = "F0404F", hip = "B3223F", foot = "B3223F", hand = "B3223F", torso = "F0404F" },
	crystal = { arm = "CFDDFF", leg = "7F93DC", hip = "8E6CF0", foot = "8E6CF0", torso = "CFDDFF" },
	duck = { arm = "FFC92A", leg = "FF8A1F", hip = "FFC92A", foot = "2F8CF0", hand = "FFE04A", torso = "FFD21F" },
	octopus = { arm = "2A2F8F", leg = "3A2288", hip = "3A2288", foot = "F0509E", hand = "FF7AB8", torso = "2A2F8F" },
	dessert = { arm = "FFD3E2", leg = "FF7A92", hip = "FF5F9A", foot = "7A3A1E", hand = "FFE9F0", torso = "FF5F9A" },
} :: { [string]: { [string]: string } }

return Show
