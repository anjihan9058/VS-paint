--!strict
-- Dresses every player from their attributes. Costumes exist on each client only.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Wardrobe = require(Shared.Wardrobe)
local Dress = require(script.Parent.Dress)
local Meshes = require(script.Parent.Meshes)
local Costume = {}

type Hinge = { weld: any, home: CFrame, motion: string, side: number }
type Look = { undo: () -> (), character: Model, hinges: { Hinge }, far: boolean, showy: boolean }

local looks: { [Player]: Look } = {}
-- Showcase figures only need their moving pieces.
local figures: { [Instance]: { Hinge } } = {}

local motions: { [string]: (number, number) -> CFrame } = {
	flap = function(t, side)
		local beat = math.sin(t * 2.4)
		return CFrame.Angles(0, side * (0.1 + beat * 0.24), side * beat * 0.07)
	end,
	wag = function(t)
		return CFrame.Angles(0, math.sin(t * 3.1) * 0.4, 0)
	end,
	spin = function(t)
		return CFrame.new(0, math.sin(t * 1.6) * 0.08, 0) * CFrame.Angles(0, t * 0.9, 0)
	end,
	orbit = function(t, side)
		return CFrame.new(0, math.sin(t * 1.3) * 0.12, 0) * CFrame.Angles(0, t * side * 1.1, 0)
	end,
	roll = function(t)
		return CFrame.Angles(0, 0, t * 0.6)
	end,
	hover = function(t, side)
		local beat = math.sin(t * 2.4)
		return CFrame.new(0, math.sin(t * 1.9) * 0.16, 0)
			* CFrame.Angles(0, side * (0.1 + beat * 0.24), side * beat * 0.07)
	end,
	sway = function(t)
		return CFrame.Angles(-0.05 + math.sin(t * 1.7) * 0.07, 0, math.sin(t * 1.1) * 0.03)
	end,
}

-- A burst of glitter covers the moment of changing.
local function sparkle(character: Model)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then
		return
	end
	local spot = Instance.new("Attachment")
	local glitter = Instance.new("ParticleEmitter")
	glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glitter.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("FFD04F"))
	glitter.Lifetime = NumberRange.new(0.5, 1)
	glitter.Speed = NumberRange.new(6, 12)
	glitter.Drag = 4
	glitter.SpreadAngle = Vector2.new(180, 180)
	glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	glitter.LightEmission = 0.6
	glitter.Rate = 0
	glitter.Parent = spot
	spot.Parent = torso
	glitter:Emit(34)
	Debris:AddItem(spot, 1.5)
end

local function hingesOf(folder: Instance?): { Hinge }
	local hinges = {}
	for _, pin in ipairs(if folder then folder:GetChildren() else {}) do
		local weld = pin:FindFirstChildOfClass("Motor6D") or pin:FindFirstChildOfClass("Weld")
		local motion = pin:GetAttribute("Motion")
		if weld and motion then
			table.insert(hinges, {
				weld = weld,
				home = weld.C0,
				motion = tostring(motion),
				side = tonumber(pin:GetAttribute("Side")) or 1,
			})
		end
	end
	return hinges
end

local function take(player: Player)
	local look = looks[player]
	if look then
		looks[player] = nil
		look.undo()
	end
end

-- Full detail for the few people nearby, lighter meshes for everybody else.
local small = game:GetService("UserInputService").TouchEnabled
local closeBy, crowd = if small then 40 else 60, if small then 3 else 6
local distant: { [Player]: boolean } = {}
local waitingFor: { [Player]: boolean } = {}

local function put(player: Player)
	local character = player.Character
	local worn: any = {}
	for i, name in ipairs({ "Outfit", "Gear", "Aura" }) do
		local id = player:GetAttribute(name)
		worn[i] = if type(id) == "string" and Wardrobe.has(id) then id else nil
	end
	if not character or not (worn[1] or worn[2] or worn[3]) then
		take(player)
		return
	end
	local far = distant[player] == true
	for i = 1, 3 do
		if not Meshes.ready(worn[i], far) then
			-- Keep the old look until the new one has been built.
			if not waitingFor[player] then
				waitingFor[player] = true
				task.spawn(function()
					for k = 1, 3 do
						if worn[k] then
							Meshes.prepare(worn[k], far)
						end
					end
					waitingFor[player] = nil
					if player.Parent == Players then
						put(player)
					end
				end)
			end
			return
		end
	end
	take(player)
	local undo = Dress.put(character, worn[1], worn[2], worn[3], far)
	local showy = false
	for i = 1, 3 do
		showy = showy or Meshes.sculpted(worn[i], far)
	end
	local hinges = hingesOf(character:FindFirstChild("HalfDrawCostume"))
	local look = { undo = undo, character = character, hinges = hinges, far = far, showy = showy }
	looks[player] = look
	-- Something had to stay plain for want of memory.
	local again = Meshes.again(worn, far)
	if again then
		task.delay(again + 0.5, function()
			if looks[player] == look and player.Parent == Players then
				put(player)
			end
		end)
	end
end

-- Sorts wearers by distance and swaps the ones that crossed the line.
local function sort(eye: Vector3)
	local list = {}
	for player, look in pairs(looks) do
		if look.showy and look.character.Parent then
			table.insert(
				list,
				{ player = player, look = look, away = (look.character:GetPivot().Position - eye).Magnitude }
			)
		end
	end
	table.sort(list, function(a, b)
		return a.away < b.away
	end)
	for i, item in ipairs(list) do
		-- A little slack keeps people on the line from flickering.
		local edge = if item.look.far then closeBy - 8 else closeBy + 8
		local far = item.player ~= Players.LocalPlayer
			and (item.away > edge or i > crowd + (if item.look.far then 0 else 1))
		if far ~= item.look.far then
			distant[item.player] = far
			put(item.player)
		end
	end
end

-- Runs `action` on the avatar without its costume, for example to copy it.
function Costume.without(player: Player, action: () -> ())
	take(player)
	action()
	put(player)
end

function Costume.start(app: any)
	local waiting: { [Player]: boolean } = {}
	-- The pieces of an avatar arrive in a burst, so changes are collected for a moment.
	local function later(player: Player, delay: number)
		if waiting[player] then
			return
		end
		waiting[player] = true
		task.delay(delay, function()
			waiting[player] = nil
			if player.Parent == Players then
				put(player)
			end
		end)
	end
	local function watch(player: Player)
		local function arrive(character: Model)
			character.ChildAdded:Connect(function(child)
				if child:IsA("Accessory") or child:IsA("Clothing") or child:IsA("BasePart") then
					later(player, 0.3)
				end
			end)
			local head = character:WaitForChild("Head", 10)
			if head then
				head:GetPropertyChangedSignal("Size"):Connect(function()
					later(player, 0.3)
				end)
				later(player, 0.1)
			end
		end
		for _, name in ipairs({ "Outfit", "Gear", "Aura" }) do
			player:GetAttributeChangedSignal(name):Connect(function()
				later(player, 0)
				if player.Character and not app.settings.reduce then
					sparkle(player.Character)
				end
			end)
		end
		player.CharacterAdded:Connect(arrive)
		if player.Character then
			arrive(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		looks[player] = nil
		distant[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(watch, player)
	end

	-- The pieces of a figure can arrive after the figure itself.
	local function place(figure: Instance)
		task.delay(1, function()
			if figure.Parent then
				figures[figure] = hingesOf(figure)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("HalfDrawFigure"):Connect(place)
	CollectionService:GetInstanceRemovedSignal("HalfDrawFigure"):Connect(function(figure)
		figures[figure] = nil
	end)
	for _, figure in ipairs(CollectionService:GetTagged("HalfDrawFigure")) do
		place(figure)
	end

	local clock, due, sorted = 0, 0, 0
	local function swing(body: Instance, hinges: { Hinge }, eye: Vector3)
		if #hinges == 0 or not body.Parent or not body:IsA("PVInstance") then
			return
		end
		if (body:GetPivot().Position - eye).Magnitude < 120 then
			for _, hinge in ipairs(hinges) do
				local move = motions[hinge.motion]
				if move then
					local now = move(clock, hinge.side)
					if hinge.weld:IsA("Motor6D") then
						hinge.weld.Transform = now
					else
						hinge.weld.C0 = hinge.home * now
					end
				end
			end
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		sorted += dt
		if sorted > 1 then
			sorted = 0
			sort(workspace.CurrentCamera.CFrame.Position)
		end
		due += dt
		if due < 1 / 30 or app.settings.reduce then
			return
		end
		due = 0
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, look in pairs(looks) do
			swing(look.character, look.hinges, eye)
		end
		for figure, hinges in pairs(figures) do
			swing(figure, hinges, eye)
		end
	end)
end

return Costume
