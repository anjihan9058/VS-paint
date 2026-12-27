--!strict
-- Footprints behind players who wear a trail. Local parts only, drawn while people walk in the plaza.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Trail = {}
local V = Vector3.new
local C = CFrame.new
local rng = Random.new()

type Print = { parts: { BasePart }, born: number, life: number, stage: number }
type Walker = { last: Vector3?, foot: number, ribbon: { Instance }? }

local splash = { "FF7A59", "FFC845", "4FCFAE", "5AA9F7", "B48CF2", "FF8FB8" }
local bands = { "FF6B6B", "FFB347", "FFE45C", "6FDB8C", "5CB8FF", "B07CF5" }
local limit = 90

local function dab(wide: number, at: CFrame, hex: string, holder: Instance, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = "Print"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V(0.08, wide, wide)
	p.CFrame = at * CFrame.Angles(0, 0, math.rad(90))
	p.Color = Color3.fromHex(hex)
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = holder
	return p
end

-- `at` lies on the ground and faces the walking direction.
local stamps: { [string]: (CFrame, number, Instance) -> { BasePart } } = {
	pawTrail = function(at, foot, holder)
		local hex = if foot > 0 then "FF9A52" else "76B4FF"
		local parts: { BasePart } = { dab(0.95, at, hex, holder) }
		for i = -1, 1 do
			table.insert(parts, dab(0.4, at * C(i * 0.43, 0, -0.72 + math.abs(i) * 0.2), hex, holder))
		end
		return parts
	end,
	goldTrail = function(at, _, holder)
		local parts: { BasePart } = { dab(0.8, at, "FFC83D", holder, true) }
		for i = 0, 2 do
			local spot = C(rng:NextNumber(-0.7, 0.7), 0, rng:NextNumber(-0.7, 0.7))
			table.insert(parts, dab(0.16 + i * 0.05, at * spot, "FFE9A6", holder, true))
		end
		return parts
	end,
	splashTrail = function(at, foot, holder)
		local hex = splash[rng:NextInteger(1, #splash)]
		local parts: { BasePart } = { dab(rng:NextNumber(1, 1.5), at, hex, holder) }
		for i = 1, 4 do
			local turn = CFrame.Angles(0, i * 1.6 + foot + rng:NextNumber(0, 0.8), 0)
			local reach = rng:NextNumber(0.6, 1.25)
			table.insert(parts, dab(rng:NextNumber(0.24, 0.55), at * turn * C(0, 0, reach), hex, holder))
		end
		return parts
	end,
}

-- Six flat ribbons side by side make a rainbow brush stroke on the ground.
local function ribbon(root: BasePart, height: number): { Instance }
	local made: { Instance } = {}
	local nails: { Attachment } = {}
	for i = 0, #bands do
		local nail = Instance.new("Attachment")
		nail.Name = "HalfDrawRibbon"
		nail.Position = V((i / #bands - 0.5) * 2.5, 0.12 - height, 0.5)
		nail.Parent = root
		nails[i + 1] = nail
		table.insert(made, nail)
	end
	for i, hex in ipairs(bands) do
		local line = Instance.new("Trail")
		line.Attachment0 = nails[i]
		line.Attachment1 = nails[i + 1]
		line.Color = ColorSequence.new(Color3.fromHex(hex))
		line.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		line.Lifetime = 2.2
		line.MinLength = 0.2
		line.LightInfluence = 0.5
		line.Parent = root
		table.insert(made, line)
	end
	local glitter = Instance.new("ParticleEmitter")
	glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glitter.Rate = 9
	glitter.Lifetime = NumberRange.new(0.6, 1.1)
	glitter.Speed = NumberRange.new(1, 3)
	glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	glitter.SpreadAngle = Vector2.new(60, 60)
	glitter.LightEmission = 0.5
	glitter.Parent = nails[4]
	return made
end

-- Lays a short piece of a trail behind the origin for shop previews. Figures there face -Z.
function Trail.sample(id: string, holder: Instance): boolean
	if id == "rainbowTrail" then
		for i, hex in ipairs(bands) do
			local strip = Instance.new("Part")
			strip.Name = "Print"
			strip.Size = V(2.5 / #bands, 0.08, 7)
			strip.CFrame = C((i - 0.5) / #bands * 2.5 - 1.25, 0.04, 3.1)
			strip.Color = Color3.fromHex(hex)
			strip.Material = Enum.Material.SmoothPlastic
			strip.Anchored = true
			strip.Parent = holder
		end
		return true
	end
	local stamp = stamps[id]
	if not stamp then
		return false
	end
	for i = 0, 3 do
		local foot = if i % 2 == 0 then 1 else -1
		stamp(C(foot * 0.6, 0.04, 0.4 + i * 1.75), foot, holder)
	end
	return true
end

function Trail.start(app: any)
	local holder = Instance.new("Folder")
	holder.Name = "Footprints"
	holder.Parent = workspace
	local prints: { Print } = {}
	local walkers: { [Player]: Walker } = {}
	local clock, due = 0, 0

	local function clear(walker: Walker)
		for _, object in ipairs(walker.ribbon or {}) do
			object:Destroy()
		end
		walker.ribbon = nil
	end
	Players.PlayerRemoving:Connect(function(player)
		walkers[player] = nil
	end)

	local function step(player: Player)
		local id = player:GetAttribute("Trail") :: string?
		local walker: any = walkers[player] or { foot = 1 }
		walkers[player] = walker
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local human = character and character:FindFirstChildOfClass("Humanoid")
		if not id or not root or not root:IsA("BasePart") or not human then
			clear(walker)
			walker.last = nil
			return
		end
		local height = human.HipHeight + root.Size.Y / 2
		if human.RigType == Enum.HumanoidRigType.R6 then
			height = root.Size.Y * 1.5
		end
		if id == "rainbowTrail" then
			local first = walker.ribbon and walker.ribbon[1]
			if not first or first.Parent ~= root then
				clear(walker)
				walker.ribbon = ribbon(root, height)
			end
			return
		end
		clear(walker)
		local stamp = stamps[id]
		local spot = root.Position
		local last = walker.last
		if not stamp or not last then
			walker.last = spot
			return
		end
		local move = V(spot.X - last.X, 0, spot.Z - last.Z)
		if move.Magnitude < 2.3 then
			return
		end
		walker.last = spot
		if move.Magnitude > 12 or human.FloorMaterial == Enum.Material.Air then
			return
		end
		walker.foot = -walker.foot
		local way = CFrame.lookAt(V(0, 0, 0), move)
		local side = way.RightVector * walker.foot * 0.55
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { character :: Instance, holder }
		params.RespectCanCollide = true
		local hit = workspace:Raycast(spot + side, V(0, -height - 2, 0), params)
		if hit then
			-- Lay the print on the slope, still pointing along the path.
			local right = move.Unit:Cross(hit.Normal)
			local at = CFrame.fromMatrix(hit.Position + hit.Normal * 0.05, right.Unit, hit.Normal)
			table.insert(prints, { parts = stamp(at, walker.foot, holder), born = clock, life = 5, stage = 0 })
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		due += dt
		if due < 1 / 20 then
			return
		end
		due = 0
		local phase = app.state.state
		if phase == "Lobby" or phase == "Queued" then
			local eye = workspace.CurrentCamera.CFrame.Position
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				if character and (character:GetPivot().Position - eye).Magnitude < 130 then
					step(player)
				end
			end
		end
		-- Prints fade in five steps instead of every frame. The oldest go first when there are too many.
		for i = #prints, 1, -1 do
			local item = prints[i]
			local left = item.life - (clock - item.born)
			local stage = if left > 1 then 0 else math.ceil((1 - left) * 5)
			if left <= 0 or i <= #prints - limit then
				for _, p in ipairs(item.parts) do
					p:Destroy()
				end
				table.remove(prints, i)
			elseif stage ~= item.stage then
				item.stage = stage
				for _, p in ipairs(item.parts) do
					p.Transparency = stage / 5
				end
			end
		end
	end)
end

return Trail
