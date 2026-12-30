--!strict
-- Dresses every player from their attributes. Costumes exist on each client only.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Wardrobe = require(Shared.Wardrobe)
local Dress = require(script.Parent.Dress)
local Costume = {}

type Hinge = { weld: Weld, home: CFrame, motion: string, side: number }
type Look = { undo: () -> (), character: Model, hinges: { Hinge } }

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
		local weld = pin:FindFirstChildOfClass("Weld")
		local motion = pin:GetAttribute("Motion")
		if weld and motion and pin.Name == "Hinge" then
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

local function put(player: Player)
	take(player)
	local character = player.Character
	local outfit, pack = player:GetAttribute("Outfit") :: any, player:GetAttribute("Gear") :: any
	if not character or not (Wardrobe.has(outfit) or Wardrobe.has(pack)) then
		return
	end
	local undo = Dress.put(character, outfit, pack)
	local hinges = hingesOf(character:FindFirstChild("HalfDrawCostume"))
	looks[player] = { undo = undo, character = character, hinges = hinges }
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
		for _, name in ipairs({ "Outfit", "Gear" }) do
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

	local clock, due = 0, 0
	local function swing(body: Instance, hinges: { Hinge }, eye: Vector3)
		if #hinges == 0 or not body.Parent or not body:IsA("PVInstance") then
			return
		end
		if (body:GetPivot().Position - eye).Magnitude < 120 then
			for _, hinge in ipairs(hinges) do
				local move = motions[hinge.motion]
				if move then
					hinge.weld.C0 = hinge.home * move(clock, hinge.side)
				end
			end
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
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
