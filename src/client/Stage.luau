--!strict
-- Small 3D figures and item pictures for the shop and for looking at other players.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Wardrobe = require(Shared.Wardrobe)
local Costume = require(script.Parent.CostumeController)
local Dress = require(script.Parent.Dress)
local Art = require(script.Parent.PassArt)
local Plate = require(script.Parent.PlateController)
local Meshes = require(script.Parent.Meshes)
local Trail = require(script.Parent.TrailController)
local UI = require(script.Parent.UI)
local Stage = {}
local V = Vector3.new

Stage.marks = {
	tools = "pen",
	title = "star",
	plaza = "tag",
	paper = "works",
	frame = "heart",
	outfit = "shirt",
	gear = "brush",
	aura = "star",
	trail = "paw",
} :: { [string]: string }

function Stage.soft(tint: string): Color3
	return Color3.fromHex(tint):Lerp(UI.white, 0.45)
end

-- A copy of someone's avatar standing at the origin, or nil while it is still loading.
local function copyOf(player: Player, worn: any): Model?
	local character = player.Character
	if not character or not Wardrobe.read(character) then
		return nil
	end
	local copy: Model? = nil
	Costume.without(player, function()
		local before = character.Archivable
		character.Archivable = true
		copy = character:Clone()
		character.Archivable = before
	end)
	local root = copy and copy:FindFirstChild("HumanoidRootPart")
	local human = copy and copy:FindFirstChildOfClass("Humanoid")
	if not copy or not root or not root:IsA("BasePart") or not human then
		return nil
	end
	for _, object in ipairs(copy:GetDescendants()) do
		if object:IsA("LuaSourceContainer") or object:IsA("LayerCollector") or object:IsA("Sound") then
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
	Dress.put(copy, worn.Outfit, worn.Gear, worn.Aura)
	return copy
end

-- `worn` uses the same names as the player attributes. Without a player it dresses a plain mannequin.
-- Returns a function that turns the camera around the figure.
function Stage.figure(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	worn: any,
	who: Player?,
	angle: number
): (number) -> ()
	local view = Instance.new("ViewportFrame")
	view.Name = "Figure"
	view.BackgroundTransparency = 1
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(186, 182, 198)
	view.LightColor = Color3.fromRGB(158, 150, 138)
	view.LightDirection = V(-0.5, -1, 0.8)
	UI.place(view, x, y, w, h)
	local world = Instance.new("WorldModel")
	world.Parent = view
	local prints = worn.Trail ~= nil
	local alone = prints and not who
	local ids = { worn.Outfit, worn.Gear, worn.Aura }
	local function draw()
		world:ClearAllChildren()
		if prints then
			Trail.sample(worn.Trail, world)
		end
		if alone then
			return
		end
		local model = who and copyOf(who, worn)
		if model then
			model.Parent = world
			return
		end
		local rig = Wardrobe.mannequin(CFrame.new(), 1, worn.Outfit, world)
		if Meshes.sculpted(worn.Outfit) then
			for _, part in ipairs(world:GetChildren()) do
				if part:IsA("BasePart") and not table.find({ "Head", "Eye", "Smile" }, part.Name) then
					part.Transparency = 1
				end
			end
		end
		local function plain(id: string?): string?
			return if Meshes.sculpted(id) then nil else id
		end
		Wardrobe.dress(rig, plain(worn.Outfit), plain(worn.Gear), world, plain(worn.Aura))
		Meshes.wear(rig, ids, world)
	end
	draw()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	-- Keep the block preview interactive while the shared mesh cache fills.
	if not alone then
		task.defer(function()
			local changed = false
			for i = 1, 3 do
				local id = ids[i]
				if id and not Meshes.ready(id) and view.Parent then
					Meshes.prepare(id, false, function()
						return view.Parent ~= nil
					end)
					changed = true
				end
			end
			if changed and view.Parent then
				draw()
			end
		end)
	end
	-- Wings need more room than a costume. Narrow frames step back so nothing is cut off.
	local winged = worn.Gear == "pencilWings" or Meshes.knows(worn.Gear)
	local costume = Meshes.knows(worn.Outfit)
	local spread = if winged
		then 11.8
		elseif prints or worn.Aura or costume then 8.6
		elseif worn.Gear == "easelPack" then 7.2
		else 6.9
	local eye = if winged then 4.1 elseif prints then 2.5 elseif costume then 3.65 else 3.25
	-- Very tall looks need more room above the head. Everything else keeps its framing.
	local over = 6.3 + Wardrobe.clearance(worn.Outfit, worn.Gear, worn.Aura) - eye - spread / 2
	if over > 0.8 and not alone then
		spread += over
		eye += over / 2
	end
	local away = if alone then 11 else spread * math.max(1, h / w * 0.86) / (2 * math.tan(math.rad(15)))
	local lift = if alone then 0.95 elseif prints then 0.42 else 0.12
	local focus = if alone then V(0, 0, 2.9) else V(0, eye, if prints then 1.6 else 0)
	local function turn(a: number)
		-- Figures face -Z, so the camera starts in front of them.
		local way = CFrame.Angles(0, math.pi + a, 0) * CFrame.Angles(-lift, 0, 0)
		camera.CFrame = CFrame.new(focus) * way * CFrame.new(0, 0, away)
	end
	turn(angle)
	return turn
end

-- What a catalogue item looks like, at any size.
function Stage.picture(app: any, parent: Instance, item: any, name: string, x: number, y: number, w: number, h: number)
	local size = math.min(w, h)
	local left, top = x + (w - size) / 2, y + (h - size) / 2
	if item.kind == "outfit" then
		Stage.figure(parent, x, y, w, h, { Outfit = item.id }, nil, 0.45)
	elseif item.kind == "gear" then
		Stage.figure(parent, x, y, w, h, { Gear = item.id }, nil, 2.55)
	elseif item.kind == "aura" then
		Stage.figure(parent, x, y, w, h, { Aura = item.id }, nil, 0.35)
	elseif item.kind == "trail" then
		Stage.figure(parent, x, y, w, h, { Trail = item.id }, nil, 0.5)
	elseif item.kind == "title" then
		Plate.tile(parent, item, x, y, w, h, true)
	elseif item.kind == "plaza" then
		local tall = math.min(32, h * 0.6)
		local tag = UI.box(parent, x + 4, y + (h - tall) / 2, w - 8, tall, Color3.fromHex(item.tint), tall / 2)
		UI.outline(tag, 2.5)
		UI.text(tag, name, 9, 0, w - 26, tall, 17)
	elseif item.kind == "paper" then
		local sheet = UI.box(parent, left + size * 0.12, top + 2, size * 0.76, size - 4, Color3.fromHex(item.tint), 8)
		UI.outline(sheet, 2.5)
		local page = UI.box(sheet, size * 0.08, size * 0.2, size * 0.6, size * 0.6, UI.white, 5)
		UI.mark(page, "cat", size * 0.08, size * 0.14, size * 0.44)
	elseif item.kind == "frame" then
		local frame = UI.box(parent, left + 3, top + 3, size - 6, size - 6, Color3.fromHex(item.tint), 7)
		UI.outline(frame, 2.5)
		local page = UI.box(frame, size * 0.1, size * 0.1, size * 0.8 - 6, size * 0.8 - 6, UI.white, 2)
		UI.mark(page, "cat", size * 0.12, size * 0.2, size * 0.52)
	else
		local tile = UI.box(parent, left + 2, top + 2, size - 4, size - 4, Color3.fromHex(item.tint), 12)
		if not Art.place(tile, item.pass, app.settings.fallback) then
			UI.mark(tile, Stage.marks[item.kind], size * 0.22, size * 0.22, size * 0.5)
		end
	end
end

return Stage
