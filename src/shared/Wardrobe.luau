--!strict
-- Costumes and back gear built from plain parts, so nothing waits for an upload review.
-- One builder dresses live characters (welded), showcase figures (anchored) and shop previews.
-- Offsets are written for a classic body: the front is -Z, and heads are 1.2 studs tall.
local Show = require(if script then script.Parent.ShowBlocks else "./ShowBlocks")
local Wardrobe = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local ink, paper, gold, coral, mint = "2B2845", "FFF4DA", "FFC845", "FF7A59", "4FCFAE"
local sky, lilac, pink = "5AA9F7", "B48CF2", "FF8FB8"
local crayons = { coral, "FFA24D", gold, "7FD36B", mint, sky, lilac, pink }

export type Limb = { cf: CFrame, size: Vector3, part: BasePart?, kind: string, side: number }
export type Rig = { head: Limb, torso: Limb, limbs: { Limb } }

local function angles(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local function fasten(host: BasePart, p: BasePart)
	local weld = Instance.new("Weld")
	weld.Part0 = host
	weld.Part1 = p
	weld.C0 = host.CFrame:ToObjectSpace(p.CFrame)
	weld.Parent = p
end

-- Places parts relative to one limb. `s` stretches the design to the size of the wearer.
local function kit(frame: CFrame, host: BasePart?, s: number, holder: Instance)
	local self = { s = s }
	local function put(p: any, name: string, size: Vector3, at: CFrame, hex: string, material: any): any
		p.Name = name
		p.Size = size * s
		p.CFrame = frame * (at.Rotation + at.Position * s)
		p.Color = Color3.fromHex(hex)
		p.Material = material or Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.RootPriority = -127
		p.CastShadow = size.X * size.Y * size.Z > 0.1
		p.Anchored = host == nil
		p.Parent = holder
		if host then
			fasten(host, p)
		end
		return p
	end
	function self.block(name: string, size: Vector3, at: CFrame, hex: string, material: Enum.Material?): Part
		return put(Instance.new("Part"), name, size, at, hex, material)
	end
	function self.wedge(name: string, size: Vector3, at: CFrame, hex: string, material: Enum.Material?): WedgePart
		return put(Instance.new("WedgePart"), name, size, at, hex, material)
	end
	function self.ball(name: string, wide: number, at: CFrame, hex: string, material: Enum.Material?): Part
		local p = put(Instance.new("Part"), name, V(wide, wide, wide), at, hex, material)
		p.Shape = Enum.PartType.Ball
		return p
	end
	-- Upright cylinder.
	function self.disc(
		name: string,
		wide: number,
		tall: number,
		at: CFrame,
		hex: string,
		material: Enum.Material?
	): Part
		local p = put(Instance.new("Part"), name, V(tall, wide, wide), at * angles(0, 0, 90), hex, material)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	function self.blob(name: string, size: Vector3, at: CFrame, hex: string, material: Enum.Material?): Part
		local p = put(Instance.new("Part"), name, size, at, hex, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	-- Everything built with the returned kit hangs on one hidden hinge, so a whole wing moves with one weld.
	function self.hinge(at: CFrame, motion: string, side: number): any
		local pin = self.block("Hinge", V(0.1, 0.1, 0.1), at, ink)
		pin.Transparency = 1
		pin.CastShadow = false
		pin:SetAttribute("Motion", motion)
		pin:SetAttribute("Side", side)
		return kit(frame, if host then pin else nil, s, holder)
	end
	return self
end

-- Rings around a sleeve or a trouser leg, measured on the limb itself.
local function bands(limb: Limb, spots: { number }, tall: number, hex: string, holder: Instance)
	local around = kit(limb.cf, limb.part, 1, holder)
	for _, spot in ipairs(spots) do
		local size = V(limb.size.X + 0.06, tall * limb.size.X, limb.size.Z + 0.06)
		around.block("Band", size, C(0, (spot - 0.5) * limb.size.Y, 0), hex, Material.Fabric)
	end
end

local function sparkle(p: BasePart, hexes: { string }, rate: number, size: number, speed: number, face: Enum.NormalId)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex(hexes[1]), Color3.fromHex(hexes[2]))
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(speed * 0.7, speed)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.EmissionDirection = face
	e.SpreadAngle = Vector2.new(18, 18)
	e.LightEmission = 0.5
	e.Parent = p
end

local function beret(head: any, hex: string, band: string)
	local tilt = C(-0.12, 0.66, 0.02) * angles(4, 0, 13)
	head.disc("BeretBand", 1.36, 0.2, tilt, band)
	head.blob("Beret", V(2, 0.62, 1.9), tilt * C(0.1, 0.24, 0), hex, Material.Fabric)
	head.disc("BeretStem", 0.14, 0.26, tilt * C(0.1, 0.62, 0), hex)
end

local function palette(kitted: any, at: CFrame, wide: number)
	kitted.blob("Palette", V(wide, wide * 0.8, 0.12), at, "E8B985")
	for i, hex in ipairs({ coral, gold, mint, sky, lilac }) do
		local a = rad(200 - i * 44)
		local spot = at * C(math.cos(a) * wide * 0.32, math.sin(a) * wide * 0.24, -0.08)
		kitted.blob("PaletteDab", V(wide * 0.18, wide * 0.16, 0.12), spot, hex)
	end
end

-- Costumes ------------------------------------------------------------------------------------------

-- Each builder gets a kit for the head, a kit for the chest, the whole rig and the folder for its parts.
local outfits: { [string]: (any, any, Rig, Instance) -> () } = {}

function outfits.apron(head, torso, _, _)
	beret(head, coral, ink)
	torso.block("Bib", V(1.5, 1.05, 0.1), C(0, 0.05, -0.56), paper, Material.Fabric)
	torso.block("Skirt", V(2.12, 0.9, 0.12), C(0, -0.92, -0.57), paper, Material.Fabric)
	torso.block("Belt", V(2.14, 0.16, 1.14), C(0, -0.5, 0), ink)
	torso.block("Pocket", V(0.9, 0.5, 0.08), C(0.3, -0.92, -0.66), coral)
	for _, side in ipairs({ -1, 1 }) do
		torso.block("Strap", V(0.18, 0.95, 0.08), C(side * 0.6, 0.45, -0.57), ink)
		torso.block("Strap", V(0.18, 0.08, 1.16), C(side * 0.6, 0.86, 0), ink)
	end
	for i, dab in ipairs({ { -0.45, 0.2, sky }, { 0.25, 0.34, gold }, { -0.2, -0.2, mint }, { -0.7, -0.95, pink } }) do
		local wide = 0.26 + i % 2 * 0.1
		torso.blob("Dab", V(wide, wide, 0.06), C(dab[1], dab[2], -0.64), dab[3])
	end
	torso.disc("PocketBrush", 0.1, 0.8, C(0.42, -0.56, -0.66) * angles(0, 0, -10), "C98E57")
	torso.blob("PocketBrush", V(0.18, 0.34, 0.16), C(0.52, -0.05, -0.66), sky)
	-- A crayon behind the ear.
	head.disc("EarCrayon", 0.16, 0.9, C(0.66, 0.1, 0) * angles(78, 0, 0), gold)
end

-- Face and body split into flat planes, with both eyes on one side of the nose.
function outfits.cubist(head, torso, rig, holder)
	beret(head, ink, coral)
	local function face(u: number, v: number, deep: number, roll: number?): CFrame
		return C(-u, v, -0.64 - deep) * angles(0, 0, -(roll or 0))
	end
	head.block("Plane", V(0.76, 0.98, 0.24), face(-0.37, -0.28, 0), "FF9A52")
	head.block("Plane", V(0.76, 0.6, 0.3), face(-0.37, 0.48, 0), gold)
	head.block("Plane", V(0.74, 1.12, 0.3), face(0.37, 0.22, 0), sky)
	head.block("Plane", V(0.62, 0.48, 0.24), face(0.31, -0.57, 0), mint)
	-- Side planes break the outline of the head.
	head.wedge("Plane", V(0.3, 0.7, 0.5), C(0.82, -0.1, -0.5) * angles(0, 90, 0), "E8603F")
	head.wedge("Plane", V(0.3, 0.9, 0.44), C(-0.8, 0.3, -0.5) * angles(0, -90, 0), "3E8BDB")
	head.block("Plane", V(0.5, 0.5, 0.5), C(-0.74, -0.42, -0.42) * angles(0, 45, 20), lilac)
	-- Contours.
	for _, line in ipairs({
		{ 0, 0.02, 0.09, 1.62, 0 },
		{ -0.38, 0.19, 0.76, 0.08, 0 },
		{ 0.32, -0.33, 0.62, 0.08, 0 },
		{ -0.74, 0, 0.08, 1.56, 0 },
		{ 0.73, 0.22, 0.08, 1.14, 0 },
	}) do
		head.block("Contour", V(line[3], line[4], 0.1), face(line[1], line[2], 0.14, line[5]), ink)
	end
	-- A long nose in profile.
	head.wedge("Nose", V(0.2, 0.92, 0.5), C(-0.24, -0.06, -0.86) * angles(0, 90, 0), paper)
	head.block("NoseEdge", V(0.09, 0.96, 0.22), C(0.02, -0.06, -0.86), ink)
	-- One eye looks ahead, the other looks sideways from the forehead.
	head.blob("Eye", V(0.56, 0.34, 0.16), face(-0.38, 0.02, 0.16), "FFFFFF")
	head.blob("Pupil", V(0.24, 0.26, 0.12), face(-0.34, 0.02, 0.24), ink)
	head.block("Brow", V(0.6, 0.1, 0.12), face(-0.38, 0.3, 0.16, 8), ink)
	head.blob("Eye", V(0.34, 0.52, 0.16), face(0.42, 0.46, 0.18, 14), "FFFFFF")
	head.blob("Pupil", V(0.22, 0.24, 0.12), face(0.45, 0.42, 0.26), ink)
	head.block("Brow", V(0.5, 0.1, 0.12), face(0.42, 0.84, 0.18, -16), ink)
	head.block("Mouth", V(0.62, 0.17, 0.14), face(-0.1, -0.6, 0.18, -13), "E0405A")
	head.block("MouthLine", V(0.66, 0.05, 0.16), face(-0.1, -0.6, 0.19, -13), ink)
	head.disc("Earring", 0.24, 0.1, C(0.72, -0.56, -0.2) * angles(0, 0, 90), gold, Material.Metal)
	-- Sailor stripes under a coat of coloured planes.
	torso.block("Shirt", V(2.08, 1.72, 1.08), C(0, -0.06, 0), "FFFDF6", Material.Fabric)
	for i = 0, 3 do
		torso.block("Stripe", V(2.12, 0.18, 1.12), C(0, 0.5 - i * 0.4, 0), "31427E", Material.Fabric)
	end
	torso.block("ShirtHem", V(2.1, 0.5, 1.1), C(0, -1.1, 0), "31427E", Material.Fabric)
	torso.block("Scarf", V(1.3, 0.26, 1.16), C(0, 0.84, 0), "E0405A", Material.Fabric)
	torso.wedge("ScarfTail", V(0.14, 0.62, 0.5), C(0.2, 0.44, -0.62) * angles(0, 90, 180), "E0405A", Material.Fabric)
	torso.wedge("ScarfTail", V(0.14, 0.5, 0.4), C(-0.16, 0.5, -0.62) * angles(0, -90, 180), "C22F49", Material.Fabric)
	for i, plane in ipairs({
		{ 1.12, 0.62, 0.1, 0.8, gold, 24 },
		{ -1.14, 0.6, -0.05, 0.74, coral, -31 },
		{ 1.32, 0.3, 0.25, 0.46, lilac, 52 },
		{ -1.36, 0.26, 0.2, 0.42, mint, 12 },
	}) do
		local at = C(plane[1] :: number, plane[2] :: number, plane[3] :: number)
		local wide = plane[4] :: number
		torso.block("Shoulder", V(wide, wide, wide), at * angles(i * 17, plane[6] :: number, 28), plane[5] :: string)
	end
	palette(torso, C(0.52, -0.32, -0.66) * angles(0, 0, 14), 0.86)
	for _, limb in ipairs(rig.limbs) do
		if limb.kind == "arm" then
			local short = limb.size.Y < limb.size.X * 1.6
			bands(limb, if short then { 0.3, 0.72 } else { 0.38, 0.6, 0.82 }, 0.17, "31427E", holder)
		end
	end
end

-- Hood of the HALF DRAW cat: orange on one side and blue on the other.
function outfits.halfcat(head, torso, rig, holder)
	for side = -1, 1, 2 do
		local hex = if side == 1 then "FF9A52" else "76B4FF"
		local dark = if side == 1 then "E57F38" else "5596E6"
		head.block("Hood", V(0.92, 0.5, 1.84), C(side * 0.46, 0.92, 0.1), hex)
		head.block("Hood", V(0.3, 1.7, 1.6), C(side * 0.86, 0.02, 0.2), hex)
		head.block("Hood", V(0.92, 1.9, 0.34), C(side * 0.46, 0.04, 0.95), hex)
		head.block("Hood", V(0.92, 0.26, 1.3), C(side * 0.46, -0.78, 0.3), hex)
		head.block("HoodEdge", V(0.16, 1.5, 0.12), C(side * 0.8, -0.02, -0.66), "FFF4DA")
		-- Ears.
		for half = -1, 1, 2 do
			local ear = C(side * 0.62 + half * 0.17, 1.44, 0) * angles(0, half * -90, 0)
			head.wedge("Ear", V(0.34, 0.62, 0.34), ear, hex)
		end
		head.block("EarInner", V(0.26, 0.26, 0.06), C(side * 0.62, 1.32, -0.19) * angles(0, 0, 45), "FF9FB5")
		-- Sleepy eyes and whiskers on the brow of the hood.
		head.blob("HoodEye", V(0.26, 0.34, 0.12), C(side * 0.42, 0.98, -0.84), ink)
		head.blob("HoodGlint", V(0.09, 0.11, 0.06), C(side * 0.42 - 0.05, 1.05, -0.91), "FFFFFF")
		head.blob("Blush", V(0.24, 0.14, 0.08), C(side * 0.7, 0.8, -0.83), "FF8296")
		-- Suit.
		torso.block("Suit", V(1.05, 2.02, 1.1), C(side * 0.525, -0.16, 0), hex)
		torso.block("Paw", V(0.5, 0.18, 0.06), C(side * 0.55, -0.98, -0.58), dark)
	end
	head.block("Muzzle", V(0.34, 0.16, 0.08), C(0, 0.84, -0.84), "FFFFFF")
	head.blob("HoodNose", V(0.16, 0.12, 0.1), C(0, 0.88, -0.89), "FF6B7D")
	torso.blob("Belly", V(1.2, 1.4, 0.16), C(0, -0.2, -0.56), "FFF9EE")
	torso.block("Collar", V(1.5, 0.22, 1.16), C(0, 0.8, 0), "E0405A")
	torso.ball("Bell", 0.42, C(0, 0.64, -0.64), gold, Material.Metal)
	for _, limb in ipairs(rig.limbs) do
		if limb.kind == "arm" then
			local hex = if limb.side > 0 then "E57F38" else "5596E6"
			bands(limb, if limb.size.Y < limb.size.X * 1.6 then { 0.5 } else { 0.4, 0.66 }, 0.14, hex, holder)
		end
	end
	local tail = torso.hinge(C(0, -0.95, 0.5), "wag", 1)
	local spots = { V(0, -0.95, 0.62), V(0.1, -0.86, 1.18), V(0.24, -0.4, 1.6), V(0.3, 0.2, 1.68), V(0.2, 0.72, 1.5) }
	for i, spot in ipairs(spots) do
		tail.ball("Tail", 0.62 - i * 0.05, C(spot), if i % 2 == 1 then "FF9A52" else "76B4FF")
	end
end

-- Only for artists whose names are on the all-time board.
function outfits.master(head, torso, _, _)
	for side = -1, 1, 2 do
		for i = 0, 6 do
			local a = rad(26 + i * 24)
			local spot = C(side * math.sin(a) * 0.82, 0.42 + i * 0.03, math.cos(a) * 0.82)
			local leaf = spot * angles(0, side * (26 + i * 24), side * 40)
			head.blob("Laurel", V(0.2, 0.46, 0.1), leaf, "FFD15A", Material.Metal)
			head.blob(
				"Laurel",
				V(0.16, 0.36, 0.08),
				leaf * C(0, -0.24, 0) * angles(0, 0, side * -70),
				"E9A92F",
				Material.Metal
			)
		end
		torso.blob("Epaulette", V(1.1, 0.4, 1.2), C(side * 1.12, 0.84, 0), "FFC83D", Material.Metal)
		for i = -1, 1 do
			torso.disc("Tassel", 0.12, 0.42, C(side * 1.5, 0.52, i * 0.34), "FFE08A", Material.Metal)
		end
		torso.block("Sash", V(0.08, 0.08, 0.08), C(side * 0.9, 0.9, -0.5), gold)
	end
	-- Star ring floating over the head.
	local ring = head.hinge(C(0, 1.5, 0), "spin", 1)
	for i = 0, 7 do
		local star = C(0, 1.5, 0) * angles(0, i * 45, 0) * C(0, 0, -0.95) * angles(0, 0, 45)
		ring.block("Halo", V(0.2, 0.2, 0.08), star, if i % 2 == 0 then "FFD75E" else "FFF1B8", Material.Neon)
	end
	torso.block("Sash", V(0.5, 2.5, 1.14), C(0, -0.05, 0) * angles(0, 0, 38), "8C2F55", Material.Fabric)
	torso.block("SashEdge", V(0.09, 2.5, 1.17), C(-0.24, 0.12, 0) * angles(0, 0, 38), gold, Material.Metal)
	torso.disc("Medal", 0.72, 0.12, C(-0.42, -0.2, -0.62) * angles(90, 0, 0), "FFC83D", Material.Metal)
	torso.block("MedalStar", V(0.3, 0.3, 0.08), C(-0.42, -0.2, -0.7) * angles(0, 0, 45), "FFF4C8", Material.Neon)
	sparkle(
		torso.block("Glow", V(1.6, 0.1, 1), C(0, -1, 0), gold),
		{ "FFF6D0", "FFC845" },
		9,
		0.3,
		3,
		Enum.NormalId.Top
	)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFD98A")
	glow.Range = 9
	glow.Brightness = 0.9
	glow.Parent = torso.block("Glow", V(0.1, 0.1, 0.1), C(0, 0, 0), gold)
end

-- Back gear -----------------------------------------------------------------------------------------

local gear: { [string]: (any, Vector3) -> () } = {}

type Brush = {
	handle: string,
	tail: string,
	band: string,
	metal: string,
	rim: string,
	hair: string,
	tip: string,
	strap: string,
}

-- A flat belt from one shoulder to the other side of the waist. It lies on the body: one thick bar through the chest
-- stuck out over the neck and the hip. `body` is the size of the torso.
local function strap(back: any, body: Vector3, hex: string)
	local wide, thick, gap = 0.26, 0.08, 0.03
	local deep = body.Z / 2
	-- The frame sits above the middle of a tall classic torso. See Wardrobe.frames.
	local middleY = if body.Y > body.X * 0.95 then -0.2 else 0
	local top = V(-0.52, middleY + body.Y / 2 + gap, 0)
	local side = V(body.X / 2 + gap, middleY - body.Y / 2 + 0.36, 0)
	local along = side - top
	local lean = CFrame.Angles(0, 0, math.atan2(along.X, -along.Y))
	local middle = (top + side) / 2
	for face = -1, 1, 2 do
		local at = C(middle.X, middle.Y, face * (deep + gap) - deep) * lean
		back.block("Strap", V(wide, along.Magnitude, thick), at, hex, Material.Fabric)
	end
	local around = body.Z + (gap + thick / 2) * 2
	back.block("Strap", V(wide * 1.35, thick, around), C(top.X, top.Y, -deep), hex, Material.Fabric)
	back.block("Strap", V(thick, wide * 1.35, around), C(side.X, side.Y, -deep), hex, Material.Fabric)
	local buckle = C(middle.X, middle.Y, -deep * 2 - gap - thick * 0.6) * lean
	back.block("Buckle", V(wide + 0.12, 0.3, thick), buckle, gold, Material.Metal)
	back.block("BuckleHole", V(wide - 0.08, 0.12, thick), buckle * C(0, 0, -0.02), hex)
end

local function brush(back: any, body: Vector3, look: Brush, shine: Enum.Material?)
	local lean = C(0, 0.35, 0.3) * angles(0, 0, 38)
	back.disc("Handle", 0.34, 3.6, lean * C(0, -1.5, 0), look.handle, shine)
	back.disc("Handle", 0.42, 0.5, lean * C(0, -3.2, 0), look.tail, shine)
	back.disc("HandleBand", 0.38, 0.2, lean * C(0, -2.7, 0), look.band)
	back.disc("Ferrule", 0.62, 0.8, lean * C(0, 0.66, 0), look.metal, Material.Metal)
	back.disc("FerruleBand", 0.68, 0.12, lean * C(0, 0.46, 0), look.rim, Material.Metal)
	back.blob("Bristle", V(1, 1.7, 0.86), lean * C(0, 1.7, 0), look.hair)
	strap(back, body, look.strap)
	back.blob("Drop", V(0.26, 0.44, 0.24), lean * C(0.36, 1.5, 0), look.tip)
	return back.blob("BristlePaint", V(1.06, 1.2, 0.92), lean * C(0, 2.2, 0), look.tip)
end

function gear.bigBrush(back, body)
	brush(back, body, {
		handle = coral,
		tail = "E8603F",
		band = paper,
		metal = "D5DCEA",
		rim = "9BA6BC",
		hair = "F4DDB4",
		tip = sky,
		strap = ink,
	})
end

-- The relic of the Hall of Fame. Only this week's most recommended artist carries it.
function gear.goldBrush(back, body)
	local tip = brush(back, body, {
		handle = "FFC83D",
		tail = "E9A92F",
		band = "FFF1B8",
		metal = "FFE9A6",
		rim = "D99A2B",
		hair = "FFE08A",
		tip = "FFCF4A",
		strap = "8C2F55",
	}, Material.Metal)
	tip.Material = Material.Neon
	sparkle(tip, { "FFF6D0", "FFC845" }, 22, 0.42, 3.4, Enum.NormalId.Top)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFD98A")
	glow.Range = 11
	glow.Brightness = 1.3
	glow.Parent = tip
end

function gear.easelPack(back)
	local wood = Material.Wood
	back.block("Pack", V(1.5, 1.5, 0.5), C(0, -0.1, 0.24), "8D5B3A", Material.Fabric)
	back.block("PackFlap", V(1.6, 0.5, 0.6), C(0, 0.5, 0.25), "A9774B", Material.Fabric)
	for side = -1, 1, 2 do
		back.disc("Leg", 0.16, 4.4, C(side * 0.62, 0.8, 0.62) * angles(0, 0, side * 9), "C98E57", wood)
		back.disc("RollEnd", 0.42, 0.2, C(side * 0.9, -0.9, 0.36) * angles(0, 0, 90), paper)
	end
	back.disc("PaperRoll", 0.36, 1.6, C(0, -0.9, 0.36) * angles(0, 0, 90), "FFFFFF")
	back.block("Frame", V(2.3, 2.3, 0.16), C(0, 1.7, 0.72), ink)
	back.block("Sheet", V(2.06, 2.06, 0.1), C(0, 1.7, 0.78), "FFFFFF")
	-- Pixel cat, one half per colour.
	local rows = { "a.....b", "aa...bb", "aaaabbb", "aakabkb", "aaaabbb", ".aawbb." }
	for y, row in ipairs(rows) do
		for x = 1, #row do
			local hex = ({ a = "FF9A52", b = "76B4FF", k = ink, w = pink })[string.sub(row, x, x)]
			if hex then
				back.block("Pixel", V(0.24, 0.24, 0.06), C((x - 4) * 0.24, 2.3 - (y - 1) * 0.24, 0.85), hex)
			end
		end
	end
	back.disc("Knob", 0.24, 0.3, C(0, 3, 0.6), gold, Material.Metal)
end

function gear.pencilWings(back)
	back.disc("Hub", 0.7, 0.4, C(0, 0.4, 0.26) * angles(90, 0, 0), gold, Material.Metal)
	for side = -1, 1, 2 do
		local wing = back.hinge(C(side * 0.24, 0.4, 0.3), "flap", side)
		-- The arm of the wing. Pencils hang along it from the tip down to the shoulder.
		local arm = C(side * 0.95, 0.94, 0.34) * angles(0, side * 10, side * -52)
		wing.disc("WingArm", 0.3, 1.7, arm, "D99A2B", Material.Metal)
		for i = 1, 7 do
			local along = (7 - i) / 6
			local root = V(side * (0.36 + along * 1.24), 0.5 + along * 0.92, 0.32 + i * 0.055)
			local long = 3.3 - (i - 1) * 0.3
			local lean = C(root) * angles(0, side * 12, side * -(24 + (i - 1) * 17))
			local hex = crayons[i]
			wing.disc("Feather", 0.42, long, lean * C(0, long / 2, 0), hex)
			wing.disc("FeatherBand", 0.46, 0.18, lean * C(0, 0.32, 0), paper)
			wing.disc("FeatherWood", 0.37, 0.16, lean * C(0, long + 0.08, 0), "F0CC98")
			wing.disc("FeatherWood", 0.26, 0.18, lean * C(0, long + 0.23, 0), "F0CC98")
			wing.disc("FeatherTip", 0.14, 0.18, lean * C(0, long + 0.4, 0), hex)
		end
	end
end

function gear.paintJet(back)
	back.block("Mount", V(1.5, 1.1, 0.34), C(0, 0.05, 0.14), ink)
	for side = -1, 1, 2 do
		local hex = if side == 1 then coral else sky
		local at = C(side * 0.56, 0.05, 0.72)
		back.disc("Tank", 0.96, 1.9, at, "F2F4FA")
		back.disc("TankLabel", 1, 0.8, at * C(0, 0.05, 0), hex)
		back.blob("TankCap", V(0.96, 0.8, 0.96), at * C(0, 0.95, 0), hex)
		back.disc("TankRim", 1.04, 0.14, at * C(0, -0.92, 0), "9BA6BC", Material.Metal)
		back.disc("Nozzle", 0.6, 0.3, at * C(0, -1.14, 0), "5B5F75", Material.Metal)
		back.disc("Nozzle", 0.8, 0.2, at * C(0, -1.36, 0), "3D4056", Material.Metal)
		back.blob("Flame", V(0.6, 1.1, 0.6), at * C(0, -1.8, 0), hex, Material.Neon)
		local core = back.blob("Flame", V(0.32, 0.7, 0.32), at * C(0, -1.7, 0), "FFFFFF", Material.Neon)
		sparkle(core, { "FFFFFF", hex }, 28, 0.55, 9, Enum.NormalId.Bottom)
	end
	back.blob("Gauge", V(0.5, 0.5, 0.2), C(0, 0.2, 0.36), gold)
end

-- Body paint ----------------------------------------------------------------------------------------

-- Colours for the wearer's own arms, legs and hands. Nil keeps the skin and clothes of the avatar.
local paints: { [string]: (string, number) -> string? } = {
	cubist = function(kind)
		return ({ arm = "FFFDF6", leg = "31427E", foot = ink, torso = "FFFDF6", hip = "31427E" } :: any)[kind]
	end,
	halfcat = function(kind, side)
		if kind == "hand" or kind == "foot" then
			return "FFF9EE"
		elseif kind == "arm" or kind == "leg" then
			return if side > 0 then "FF9A52" else "76B4FF"
		end
		return nil
	end,
	master = function(kind)
		return if kind == "face" then nil else "FFC83D"
	end,
}

function Wardrobe.paint(outfit: string?, kind: string, side: number): string?
	local find = outfit and paints[outfit]
	return if find then find(kind, side) else nil
end

-- What has to go so that the costume reads well: "hat", or "all" for suits that cover the avatar.
Wardrobe.hides = {
	apron = "hat",
	master = "hat",
	cubist = "all",
	halfcat = "all",
	dragon = "all",
	galaxy = "hat",
	crystal = "all",
	duck = "all",
	octopus = "all",
	dessert = "all",
	frostDragon = "all",
	stormDragon = "all",
	kingDragon = "all",
	shark = "all",
	boxRobot = "all",
	operator = "hat",
} :: { [string]: string }
-- The wearer turns into a golden statue, hair and all.
Wardrobe.statue = { master = true } :: { [string]: boolean }
-- Extra studs above the head, so a name plate clears ears, hats and halos.
Wardrobe.height = {
	apron = 0.5,
	cubist = 0.5,
	halfcat = 0.7,
	master = 0.9,
	easelPack = 0.4,
	pencilWings = 0.6,
	galaxy = 1.5,
	dragon = 2.4,
	crystal = 1.7,
	galaxyWings = 1.4,
	dragonWings = 1.5,
	crystalWings = 1.7,
	haloAura = 1.9,
	duck = 1.6,
	octopus = 2.9,
	dessert = 2.8,
	brushArms = 1.6,
	candyWings = 1.5,
	brushTail = 2.6,
	rainCloud = 4,
	frostDragon = 2.9,
	stormDragon = 3.5,
	kingDragon = 3.2,
	shark = 2.5,
	boxRobot = 2.5,
	operator = 2.8,
	frostWings = 2.4,
	stormWings = 3,
	dragonCoil = 3.4,
	babyDragon = 1.6,
	crayonRocket = 1.8,
} :: {
	[string]: number,
}
-- How far things that float overhead rise to stay clear of a tall hat.
function Wardrobe.lift(outfit: string?): number
	return math.max(0, (Wardrobe.height[outfit or ""] or 0) - 0.9)
end
-- The full height of a look above the head.
function Wardrobe.clearance(outfit: string?, pack: string?, aura: string?): number
	local over = Wardrobe.height[aura or ""] or 0
	if aura == "rainCloud" then
		over += Wardrobe.lift(outfit)
	end
	return math.max(Wardrobe.height[outfit or ""] or 0, Wardrobe.height[pack or ""] or 0, over)
end

-- Plain stand-ins for the sculpted showpieces, used where a game may not create meshes.
local auras: { [string]: (any) -> () } = Show.auras
local function cuffs(rig: Rig, hex: string, material: Enum.Material, holder: Instance)
	for _, limb in ipairs(rig.limbs) do
		if limb.kind == "arm" or limb.kind == "leg" then
			local around = kit(limb.cf, limb.part, 1, holder)
			local size = V(limb.size.X + 0.08, 0.14 * limb.size.X, limb.size.Z + 0.08)
			around.block("Cuff", size, C(0, -0.32 * limb.size.Y, 0), hex, material)
		end
	end
end
for id, build in pairs(Show.outfits) do
	outfits[id] = function(head, torso, rig, holder)
		build(head, torso, rig, function(_, hex: string, material: Enum.Material)
			cuffs(rig, hex, material, holder)
		end)
	end
	paints[id] = function(kind)
		return Show.paints[id][kind]
	end
end
for id, build in pairs(Show.gear) do
	gear[id] = build
end

-- Entry points --------------------------------------------------------------------------------------

local names: { [string]: { kind: string, side: number } } = {
	LeftUpperArm = { kind = "arm", side = -1 },
	LeftLowerArm = { kind = "arm", side = -1 },
	LeftHand = { kind = "hand", side = -1 },
	RightUpperArm = { kind = "arm", side = 1 },
	RightLowerArm = { kind = "arm", side = 1 },
	RightHand = { kind = "hand", side = 1 },
	LeftUpperLeg = { kind = "leg", side = -1 },
	LeftLowerLeg = { kind = "leg", side = -1 },
	LeftFoot = { kind = "foot", side = -1 },
	RightUpperLeg = { kind = "leg", side = 1 },
	RightLowerLeg = { kind = "leg", side = 1 },
	RightFoot = { kind = "foot", side = 1 },
	LowerTorso = { kind = "hip", side = 0 },
	["Left Arm"] = { kind = "arm", side = -1 },
	["Right Arm"] = { kind = "arm", side = 1 },
	["Left Leg"] = { kind = "leg", side = -1 },
	["Right Leg"] = { kind = "leg", side = 1 },
}

local function limbOf(part: BasePart, kind: string, side: number): Limb
	return { cf = part.CFrame, size = part.Size, part = part, kind = kind, side = side }
end

-- What a body part is, and on which side: -1 for left, 1 for right.
function Wardrobe.kind(name: string): (string?, number)
	if name == "Head" then
		return "head", 0
	elseif name == "UpperTorso" or name == "Torso" then
		return "torso", 0
	end
	local info = names[name]
	if info then
		return info.kind, info.side
	end
	return nil, 0
end

-- Reads R6 and R15 bodies. Returns nil while a character is still loading.
function Wardrobe.read(body: Instance): Rig?
	local head = body:FindFirstChild("Head")
	local torso = body:FindFirstChild("UpperTorso") or body:FindFirstChild("Torso")
	if not (head and torso and head:IsA("BasePart") and torso:IsA("BasePart")) then
		return nil
	end
	local limbs = {}
	for name, info in pairs(names) do
		local part = body:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(limbs, limbOf(part, info.kind, info.side))
		end
	end
	return { head = limbOf(head, "head", 0), torso = limbOf(torso, "torso", 0), limbs = limbs }
end

-- Scale of the head and body, and the middle of the chest.
function Wardrobe.frames(rig: Rig): (number, number, CFrame)
	-- Classic R6 heads report 2 x 1 x 1 but are drawn as a 1.25 cube.
	local wide, tall = rig.head.size.X, rig.head.size.Y
	local headScale = math.clamp(if wide > tall * 1.6 then tall * 1.06 else math.max(wide, tall) / 1.2, 0.6, 3)
	local bodyScale = math.clamp(rig.torso.size.X / 2, 0.6, 3)
	-- R6 torsos reach lower than the upper torso of an R15 body, so their centre is lower too.
	local lift = if rig.torso.size.Y > rig.torso.size.X * 0.95 then 0.2 * bodyScale else 0
	return headScale, bodyScale, rig.torso.cf * C(0, lift, 0)
end

function Wardrobe.dress(rig: Rig, outfit: string?, pack: string?, holder: Instance, aura: string?)
	local headScale, bodyScale, chest = Wardrobe.frames(rig)
	if outfit and outfits[outfit] then
		local head = kit(rig.head.cf, rig.head.part, headScale, holder)
		outfits[outfit](head, kit(chest, rig.torso.part, bodyScale, holder), rig, holder)
	end
	if pack and gear[pack] then
		local deep = rig.torso.size.Z / 2 + (if outfit == "halfcat" or outfit == "cubist" then 0.06 else 0)
		gear[pack](kit(chest * C(0, 0, deep), rig.torso.part, bodyScale, holder), rig.torso.size / bodyScale)
	end
	if aura and auras[aura] then
		auras[aura](kit(chest, rig.torso.part, bodyScale, holder))
	end
end

function Wardrobe.has(id: string?): boolean
	return id ~= nil and (outfits[id] ~= nil or gear[id] ~= nil or auras[id] ~= nil)
end

-- A plain figure for showcases and shop previews. `base` is the ground below its feet, facing -Z.
-- With a `stand` it is welded to that part and turns with it.
function Wardrobe.mannequin(base: CFrame, scale: number, outfit: string?, holder: Instance, stand: BasePart?): Rig
	local s = scale
	local gilded = outfit ~= nil and Wardrobe.statue[outfit] == true
	local function limb(name: string, kind: string, side: number, size: Vector3, at: CFrame, hex: string): Limb
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.CFrame = base * (at.Rotation + at.Position * s)
		p.Color = Color3.fromHex(Wardrobe.paint(outfit, kind, side) or hex)
		p.Material = if gilded and kind ~= "face" then Material.Metal else Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = stand == nil
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = holder
		if stand then
			fasten(stand, p)
		end
		return { cf = p.CFrame, size = p.Size, part = if stand then p else nil, kind = kind, side = side }
	end
	local skin, cloth = "F6CFA6", "4C6FB3"
	local limbs = {}
	for side = -1, 1, 2 do
		table.insert(limbs, limb("Leg", "leg", side, V(0.94, 1.56, 0.96), C(side * 0.49, 1.2, 0), cloth))
		table.insert(limbs, limb("Shoe", "foot", side, V(0.98, 0.42, 1.08), C(side * 0.49, 0.21, -0.05), ink))
		local arm = C(side * 1.5, 3, 0) * angles(0, 0, side * 5)
		table.insert(limbs, limb("Arm", "arm", side, V(0.9, 1.5, 0.92), arm * C(0, 0.2, 0), "FFF1D6"))
		table.insert(limbs, limb("Hand", "hand", side, V(0.84, 0.4, 0.86), arm * C(0, -0.75, 0), skin))
	end
	limb("Hip", "hip", 0, V(1.96, 0.42, 0.98), C(0, 2.14, 0), cloth)
	local torso = limb("Torso", "torso", 0, V(2, 1.64, 1), C(0, 3.14, 0), "FFF1D6")
	local head = limb("Head", "head", 0, V(1.2, 1.2, 1.2), C(0, 4.6, 0), skin)
	if not (outfit and outfits[outfit] and Wardrobe.hides[outfit] == "all" and outfit == "cubist") then
		for side = -1, 1, 2 do
			limb("Eye", "face", 0, V(0.15, 0.27, 0.05), C(side * 0.21, 4.7, -0.61), ink)
			limb("Smile", "face", 0, V(0.17, 0.07, 0.05), C(side * 0.15, 4.4, -0.61) * angles(0, 0, side * 24), ink)
		end
		limb("Smile", "face", 0, V(0.19, 0.07, 0.05), C(0, 4.36, -0.61), ink)
	end
	return { head = head, torso = torso, limbs = limbs }
end

return Wardrobe
