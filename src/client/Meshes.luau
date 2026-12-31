--!strict
-- Turns the sculpted showpieces into meshes and hangs them on a body.
-- Each design is built once per device and shared by everyone who wears it.
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Sculpt = require(Shared.Sculpt)
local Show = require(Shared.Showpieces)
local Wardrobe = require(Shared.Wardrobe)
local Sparks = require(script.Parent.Sparks)
local Meshes = {}

type Cast = { part: MeshPart, piece: any, middle: Vector3, size: Vector3 }
local casts: { [string]: { Cast } } = {}
-- One design at a time. Each one takes a share of a small memory budget while it is being made, and a shop page
-- asks for many at once.
local working = false
-- A design that found no room stays plain until this moment, and then gets another try.
local resting: { [string]: number } = {}
local misses: { [string]: number } = {}
-- Experiences without the mesh setting fall back to plain parts for good: nothing was ever made there.
local broken, made, failures = false, false, 0

local materials: { [string]: Enum.Material } = {
	matte = Enum.Material.SmoothPlastic,
	wet = Enum.Material.SmoothPlastic,
	metal = Enum.Material.Metal,
	glow = Enum.Material.Neon,
	gem = Enum.Material.Glass,
	glass = Enum.Material.Glass,
}

local function name(id: string, far: boolean?): string
	return if far then id .. "/far" else id
end

local function bake(clay: any, mesh: any): MeshPart
	local solid = table.create(#clay.tones, 1)
	local spots = mesh:BatchAdd(Enum.MeshAttribute.Vertex, clay.verts)
	local tones = mesh:BatchAdd(Enum.MeshAttribute.Color, clay.tones, solid)
	local corners, paints = {}, {}
	for i = 1, #clay.tris, 3 do
		local a, b, c = clay.tris[i], clay.tris[i + 1], clay.tris[i + 2]
		table.insert(corners, { spots[a], spots[b], spots[c] })
		table.insert(paints, { tones[a], tones[b], tones[c] })
	end
	local faces = mesh:BatchAdd(Enum.MeshAttribute.Face, corners)
	mesh:BatchSetFaceAttributes(faces, paints)
	local _, still = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	assert(still and still.SourceType ~= Enum.ContentSourceType.None, "The mesh could not be kept")
	local part = AssetService:CreateMeshPartAsync(still, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Performance,
	})
	return part
end

local function cast(piece: any): Cast
	local middle, size = Sculpt.centre(piece.clay)
	local mesh = assert(AssetService:CreateEditableMesh(), "No room for another mesh") :: any
	local ok, part = pcall(bake, piece.clay, mesh)
	-- Also after a failure, or its memory stays taken.
	mesh:Destroy()
	assert(ok, part)
	part.Name = "Piece"
	-- Full white neon would bloom until its colours are gone.
	part.Color = if piece.material == "glow" then Color3.new(0.7, 0.7, 0.7) else Color3.new(1, 1, 1)
	part.Material = materials[piece.material]
	part.Transparency = if piece.material == "glass" then 0.45 elseif piece.material == "gem" then 0.12 else 0
	part.Reflectance = if piece.material == "wet" then 0.08 else 0
	part.CastShadow = piece.material ~= "glow" and piece.material ~= "glass"
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.RootPriority = -127
	-- The clay is no longer needed.
	piece.clay = nil
	return { part = part, piece = piece, middle = middle, size = size }
end

-- From a distance only glow stands out, so the other materials share one mesh. That halves the parts.
local function simpler(pieces: { any }): { any }
	local list, found = {}, {}
	for _, piece in ipairs(pieces) do
		if piece.material == "glass" then
			continue
		end
		local solid = if piece.material == "glow" then "glow" else "matte"
		local key = `{piece.host} {piece.motion} {piece.side} {piece.pivot} {piece.waist} {solid}`
		local other = found[key]
		if other then
			Sculpt.join(other.clay, piece.clay)
		else
			piece.material = solid
			found[key] = piece
			table.insert(list, piece)
		end
	end
	return list
end

function Meshes.knows(id: string?): boolean
	return id ~= nil and Show.build[id] ~= nil
end

function Meshes.ready(id: string?, far: boolean?): boolean
	if id == nil or broken or Show.build[id] == nil then
		return true
	end
	local key = name(id, far)
	return casts[key] ~= nil or (resting[key] or 0) > os.clock()
end

-- Seconds until a design that had to stay plain gets another try. Nothing when none of these is waiting for one.
function Meshes.again(ids: { string? }, far: boolean?): number?
	local soon: number? = nil
	for i = 1, 3 do
		local id = ids[i]
		local at = id and not broken and resting[name(id, far)]
		if at then
			soon = math.min(soon or math.huge, math.max(0, at - os.clock()))
		end
	end
	return soon
end

-- True when this design is worn as a mesh. False means the plain version has to do.
function Meshes.sculpted(id: string?, far: boolean?): boolean
	return id ~= nil and casts[name(id, far)] ~= nil
end

local function build(id: string, far: boolean?): { Cast }
	Sculpt.setDetail(if far then 0.5 else 1)
	local pieces = Show.build[id]()
	Sculpt.setDetail(1)
	if far then
		pieces = simpler(pieces)
	end
	local list = {}
	for _, piece in ipairs(pieces) do
		table.insert(list, cast(piece))
		task.wait()
	end
	return list
end

-- Builds a design. Yields until it is there or known to be impossible for now. Whoever has to wait for their turn
-- can say in `wanted` whether they still need it.
function Meshes.prepare(id: string, far: boolean?, wanted: (() -> boolean)?)
	local key = name(id, far)
	while working do
		task.wait()
	end
	if Meshes.ready(id, far) or (wanted and not wanted()) then
		return
	end
	working = true
	Sparks.prepare()
	local ok, result = false, nil :: any
	for try = 0, 2 do
		-- Other pictures and meshes give their memory back within moments.
		task.wait(try * 0.6)
		ok, result = pcall(build, id, far)
		Sculpt.setDetail(1)
		if ok then
			break
		end
	end
	if ok then
		casts[key] = result
		resting[key], misses[key] = nil, nil
		made = true
	else
		failures += 1
		broken = not made and failures >= 3
		misses[key] = (misses[key] or 0) + 1
		resting[key] = os.clock() + math.min(240, 15 * 2 ^ misses[key])
		warn("HALF DRAW uses plain costumes: " .. tostring(result))
	end
	working = false
end

local function join(host: BasePart, part: BasePart, at: CFrame)
	local weld = Instance.new("Weld")
	weld.Part0 = host
	weld.Part1 = part
	weld.C0 = at
	weld.Parent = part
end

-- Trimmings sit on one half of a jointed limb. Limbs in one piece wear everything.
local function covers(host: string, limb: Wardrobe.Limb): boolean
	local upper = limb.part ~= nil and string.find(limb.part.Name, "Upper") ~= nil
	if host == "cuff" then
		return limb.kind == "arm" and not upper
	elseif host == "shin" then
		return limb.kind == "leg" and not upper
	end
	return limb.kind == host
end

-- Places that belong to the body as a whole. Everything else is cut for each limb.
local whole = { "head", "above", "torso", "back", "floor" }

local function hang(id: string, rig: Wardrobe.Rig, holder: Instance, far: boolean?, lift: number)
	local headScale, bodyScale, chest = Wardrobe.frames(rig)
	local deep = rig.torso.size.Z / 2
	-- Bodies differ in height, so things on the ground are measured from the feet.
	local sole = 0
	for _, limb in ipairs(rig.limbs) do
		if limb.kind == "foot" or limb.kind == "leg" then
			sole = math.min(sole, chest:PointToObjectSpace(limb.cf * Vector3.new(0, -limb.size.Y / 2, 0)).Y)
		end
	end
	-- Skirts and capes reach as far down on long legs as on short ones. Wings grow a little with them.
	local legs = math.clamp((-sole / bodyScale - 0.7) / 2.44, 1, 1.7)
	local span = bodyScale * math.min(legs, 1.15)
	local floor = chest * CFrame.new(0, sole + 3.14 * bodyScale, 0)
	local moving: { [string]: { part: BasePart, middle: Vector3, scale: number } } = {}
	local function place(part: BasePart, limb: Wardrobe.Limb, frame: CFrame)
		if limb.part then
			part.Anchored = false
			part.CFrame = frame
			join(limb.part, part, limb.part.CFrame:ToObjectSpace(frame))
		else
			part.Anchored = true
			part.CFrame = frame
		end
	end
	local function hostOf(where: string): (Wardrobe.Limb, CFrame, number)
		if where == "head" then
			return rig.head, rig.head.cf, headScale
		elseif where == "above" then
			return rig.head, rig.head.cf * CFrame.new(0, lift * headScale, 0), headScale
		elseif where == "back" then
			return rig.torso, chest * CFrame.new(0, 0, deep), span
		end
		if where == "floor" then
			return rig.torso, floor, bodyScale
		end
		return rig.torso, chest, bodyScale
	end
	for _, item in ipairs(casts[name(id, far)]) do
		local piece = item.piece
		if table.find(whole, piece.host) then
			local limb, frame, s = hostOf(piece.host)
			local part = item.part:Clone()
			local middle, size = item.middle, item.size
			local waist = piece.waist
			if waist then
				middle = Vector3.new(middle.X, waist + (middle.Y - waist) * legs, middle.Z)
				size = Vector3.new(size.X, size.Y * legs, size.Z)
			end
			part.Size = size * s
			place(part, limb, frame * CFrame.new(middle * s))
			if piece.motion then
				local pivot = piece.pivot * s
				local weld = part:FindFirstChildOfClass("Weld")
				if weld and limb.part then
					-- A motor turns without rebuilding the body, unlike a weld that is moved every frame.
					weld:Destroy()
					local hinge = Instance.new("Motor6D")
					hinge.Name = "Hinge"
					hinge.Part0, hinge.Part1 = limb.part, part
					hinge.C0 = limb.part.CFrame:ToObjectSpace(frame * CFrame.new(pivot))
					hinge.C1 = CFrame.new(pivot - middle * s)
					hinge.Parent = part
					part:SetAttribute("Motion", piece.motion)
					part:SetAttribute("Side", piece.side or 1)
				end
				moving[piece.motion .. (piece.side or 1)] = { part = part, middle = item.middle, scale = s }
			end
			part.Parent = holder
		else
			for _, limb in ipairs(rig.limbs) do
				if covers(piece.host, limb) then
					local part = item.part:Clone()
					part.Size = item.size * limb.size
					place(part, limb, limb.cf * CFrame.new(item.middle * limb.size))
					part.Parent = holder
				end
			end
		end
	end
	if far then
		return
	end
	for _, spark in ipairs(Show.sparks[id] or {}) do
		local limb, frame, s = hostOf(spark.host)
		local box = Instance.new("Part")
		box.Name = "Spark"
		box.Size = (spark.box or Vector3.new(0.2, 0.2, 0.2)) * s
		box.Transparency = 1
		box.CanCollide = false
		box.CanTouch = false
		box.CanQuery = false
		box.CastShadow = false
		box.Massless = true
		place(box, limb, frame * CFrame.new(spark.at * s))
		Sparks.emit(box, spark, s)
		box.Parent = holder
	end
	for _, ribbon in ipairs(Show.ribbons[id] or {}) do
		local host = moving[ribbon.motion .. ribbon.side]
		if host then
			local ends = {}
			for i, spot in ipairs({ ribbon.a, ribbon.b }) do
				local nail = Instance.new("Attachment")
				nail.Position = (spot - host.middle) * host.scale
				nail.Parent = host.part
				ends[i] = nail
			end
			local line = Instance.new("Trail")
			line.Attachment0, line.Attachment1 = ends[1], ends[2]
			line.Color = ColorSequence.new(Color3.fromHex(ribbon.tones[1]), Color3.fromHex(ribbon.tones[2]))
			line.Transparency = NumberSequence.new(0.15, 1)
			line.WidthScale = NumberSequence.new(1, 0.2)
			line.Lifetime = ribbon.life
			line.LightEmission = 0.5
			line.LightInfluence = 0
			line.FaceCamera = true
			line.Parent = host.part
		end
	end
end

-- Wears every sculpted item in the list. The rest is left to Wardrobe.
function Meshes.wear(rig: Wardrobe.Rig, ids: { string? }, holder: Instance, far: boolean?)
	for i = 1, 3 do
		local id = ids[i]
		if id and Meshes.sculpted(id, far) then
			hang(id, rig, holder, far, Wardrobe.lift(ids[1]))
		end
	end
end

return Meshes
