--!strict
-- Small 3D figures inside the interface: shop thumbnails and the big turntable preview.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Wardrobe = require(Shared.Wardrobe)
local Costume = require(script.Parent.CostumeController)
local Dress = require(script.Parent.Dress)
local Trail = require(script.Parent.TrailController)
local UI = require(script.Parent.UI)
local Stage = {}
local V = Vector3.new

-- A copy of the player's own avatar standing at the origin, or nil while it is still loading.
local function me(outfit: string?, pack: string?): Model?
	local player = Players.LocalPlayer
	local character = player.Character
	if not character or not Wardrobe.read(character) then
		return nil
	end
	local copy: Model? = nil
	Costume.without(player, function()
		character.Archivable = true
		copy = character:Clone()
		character.Archivable = false
	end)
	local root = copy and copy:FindFirstChild("HumanoidRootPart")
	local human = copy and copy:FindFirstChildOfClass("Humanoid")
	if not copy or not root or not root:IsA("BasePart") or not human then
		return nil
	end
	for _, object in ipairs(copy:GetDescendants()) do
		if object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Sound") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored = true
			object.LocalTransparencyModifier = 0
		end
	end
	local tall = if human.RigType == Enum.HumanoidRigType.R6
		then root.Size.Y * 1.5
		else human.HipHeight + root.Size.Y / 2
	copy:PivotTo(CFrame.new(0, tall, 0) * (root.CFrame:Inverse() * copy:GetPivot()))
	Dress.put(copy, outfit, pack)
	return copy
end

-- `worn` uses the same names as the player attributes. Returns a function that turns the camera.
function Stage.figure(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	worn: any,
	own: boolean,
	angle: number
): (number) -> ()
	local view = Instance.new("ViewportFrame")
	view.Name = "Figure"
	view.BackgroundTransparency = 1
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(176, 172, 190)
	view.LightColor = Color3.fromRGB(255, 248, 236)
	view.LightDirection = V(-0.5, -1, 0.8)
	UI.place(view, x, y, w, h)
	local world = Instance.new("WorldModel")
	world.Parent = view
	local prints = worn.Trail ~= nil and Trail.sample(worn.Trail, world)
	local alone = prints and not own
	if not alone then
		local model = if own then me(worn.Outfit, worn.Gear) else nil
		if model then
			model.Parent = world
		else
			local rig = Wardrobe.mannequin(CFrame.new(), 1, worn.Outfit, world)
			Wardrobe.dress(rig, worn.Outfit, worn.Gear, world)
		end
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	-- Wings need more room than a costume. Narrow frames step back so nothing is cut off.
	local spread = if worn.Gear == "pencilWings" then 8.4 elseif worn.Gear then 6.6 else 5.7
	local eye = if alone then 2.2 elseif prints then 2.4 else 3
	local away = if alone then 13 else spread * math.max(1, h / w * 0.86) / (2 * math.tan(math.rad(15)))
	local lift = if alone then 0.95 elseif prints then 0.42 else 0.12
	local function turn(a: number)
		local side = CFrame.Angles(0, a, 0) * CFrame.Angles(-lift, 0, 0)
		local focus = V(0, if alone then 0 else eye, if alone then 2.4 elseif prints then 0.8 else 0)
		-- Figures face -Z, so the camera starts in front of them.
		camera.CFrame = CFrame.new(focus) * CFrame.Angles(0, math.pi, 0) * side * CFrame.new(0, 0, away)
	end
	turn(angle)
	return turn
end

return Stage
