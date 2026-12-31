--!strict
-- Name, title and rank above every head. Drawn on each client, so animated titles are never replicated.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Wardrobe = require(Shared.Wardrobe)
local Banners = require(script.Parent.Banners)
local Flags = require(Shared.Flags)
local Plates = require(script.Parent.Plates)
local UI = require(script.Parent.UI)
local Plate = {}

local wide, tall = 330, 124
-- Crests are taller than pills, so the board leaves room above.
local space = 230
local watched = { "Title", "Plate", "Rank", "Outfit", "Gear", "Aura", "Flag" }

type Sign = { board: BillboardGui, scale: UIScale, head: BasePart, tick: ((number) -> ())? }

-- Fills a 330 x 124 frame from the bottom up. Shop previews reuse it. Crests and the rank badge
-- above them reach over its top edge. `again` runs when a crest is ready to replace its pill.
function Plate.paint(root: Instance, name: string, worn: any, calm: boolean?, again: (() -> ())?): ((number) -> ())?
	local badge = worn.Plate and Catalog.byId[worn.Plate]
	local title = worn.Title and Catalog.byId[worn.Title]
	local size = 21
	local flag = Flags.emoji(worn.Flag)
	-- The flag sits left of the name and the pair stays centred over the head.
	local side = if flag then 32 else 0
	local span = math.min(wide - 30, Plates.width(name, size) + 30 + side)
	local left = (wide - span) / 2
	if badge then
		UI.box(root, left, tall - 30, span, 30, UI.ink, 15).BackgroundTransparency = 0.35
		local pill = UI.box(root, left, tall - 33, span, 30, Color3.fromHex(badge.tint), 15)
		UI.outline(pill, 2.5)
		UI.text(pill, name, 10 + side, 0, span - 20 - side, 30, size)
	elseif flag then
		UI.sticker(UI.text(root, name, left + 10 + side, tall - 33, span - 14 - side, 30, size + 1, UI.white), 2.5)
	else
		UI.sticker(UI.text(root, name, 10, tall - 33, wide - 20, 30, size + 1, UI.white), 2.5)
	end
	if flag then
		UI.text(root, flag, left + 8, tall - 33, 32, 30, 22, UI.white).Name = "Flag"
	end
	local tick = nil
	local crested = title and Banners.knows(title.id) and Banners.ready(title.id, again or function() end)
	if title and crested then
		tick = Banners.draw(root, title.id, title.label, wide / 2, tall - 106, 1, calm)
	elseif title then
		tick = Plates.draw(root, title, wide / 2, tall - 57, wide - 40, 36, calm)
	end
	if worn.Rank then
		local top = tall - (if crested then 222 elseif title then 118 else 74)
		local best = worn.Rank == "champion"
		local accent = if best then UI.gold else Color3.fromHex("8FEDFF")
		local back = UI.box(root, wide / 2 - 69, top, 138, 34, UI.ink, 17)
		UI.outline(back, 2.5, accent)
		UI.mark(back, if best then "crown" else "trophy", 10, 7, 20, accent)
		UI.text(back, if best then "주간 1위" else "역대 TOP 10", 33, 0, 96, 34, 17, accent)
		local leftStar = UI.box(root, wide / 2 - 97, top + 7, 20, 20, nil)
		local rightStar = UI.box(root, wide / 2 + 77, top + 7, 20, 20, nil)
		UI.mark(leftStar, "star", 0, 0, 20, accent)
		UI.mark(rightStar, "star", 0, 0, 20, accent)
		if not calm then
			local animate = tick
			tick = function(t: number)
				if animate then
					animate(t)
				end
				leftStar.Rotation = math.sin(3 * t) * 21
				rightStar.Rotation = -leftStar.Rotation
			end
		end
	end
	return tick
end

-- The crest is painted asynchronously. Replace only the requesting tile,
-- never the whole shop or a newer selection in the same slot.
function Plate.tile(
	parent: Instance,
	item: any,
	x: number,
	y: number,
	w: number,
	h: number,
	calm: boolean?
): (number) -> ()
	local tile = UI.box(parent, x, y, w, h, nil)
	local tick: ((number) -> ())? = nil
	local function draw()
		if not tile.Parent then
			return
		end
		tile:ClearAllChildren()
		if Banners.knows(item.id) and Banners.ready(item.id, draw) then
			tick = Banners.draw(tile, item.id, item.label, w / 2, h / 2, math.min(w / 340, h / 156), calm)
		else
			tick = Plates.draw(tile, item, w / 2, h / 2, w - 8, math.min(34, h * 0.5), calm)
		end
	end
	draw()
	return function(t)
		if tick then
			tick(t)
		end
	end
end

function Plate.preview(
	parent: Instance,
	name: string,
	worn: any,
	width: number,
	height: number,
	calm: boolean?
): (number) -> ()
	local crested = Banners.knows(worn.Title)
	local extent = if crested then (if worn.Rank then space else 188) elseif worn.Rank then tall else 82
	local root = UI.box(parent, 0, 0, wide, tall, nil)
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.fromOffset(width / 2, height)
	local scale = Instance.new("UIScale")
	scale.Scale = math.min(1, width / 350, height / extent)
	scale.Parent = root
	local canvas = UI.box(root, 0, 0, wide, tall, nil)
	local tick: ((number) -> ())? = nil
	local function draw()
		if canvas.Parent then
			canvas:ClearAllChildren()
			tick = Plate.paint(canvas, name, worn, calm, draw)
		end
	end
	draw()
	return function(t)
		if tick then
			tick(t)
		end
	end
end

function Plate.start(app: any, gui: Instance)
	local signs: { [Player]: Sign } = {}

	local function drop(player: Player)
		local sign = signs[player]
		if sign then
			signs[player] = nil
			sign.board:Destroy()
		end
	end

	local build: (Player) -> ()
	function build(player: Player)
		drop(player)
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		if not character or not head or not head:IsA("BasePart") then
			return
		end
		local human = character:FindFirstChildOfClass("Humanoid")
		if human then
			human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			human.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
		local worn: any = {}
		for _, name in ipairs(watched) do
			worn[name] = player:GetAttribute(name)
		end
		local extra = math.max(
			Wardrobe.height[worn.Outfit or ""] or 0,
			Wardrobe.height[worn.Gear or ""] or 0,
			Wardrobe.height[worn.Aura or ""] or 0
		)
		local board = Instance.new("BillboardGui")
		board.Name = "NamePlate"
		board.Adornee = head
		board.Size = if Banners.knows(worn.Title)
			then UDim2.fromOffset(wide + 20, space)
			else UDim2.fromOffset(wide, tall)
		-- The bottom edge sits on the offset point.
		board.SizeOffset = Vector2.new(0, 0.5)
		board.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y * 0.5 + 0.75 + extra, 0)
		board.LightInfluence = 0
		board.MaxDistance = 170
		board.ResetOnSpawn = false
		local root = UI.box(board, 0, 0, wide, tall, nil)
		root.AnchorPoint = Vector2.new(0.5, 1)
		root.Position = UDim2.fromScale(0.5, 1)
		local scale = Instance.new("UIScale")
		scale.Parent = root
		-- The heartbeat checks Reduce Motion live, including after a settings change.
		local tick = Plate.paint(root, player.DisplayName, worn, false, function()
			if signs[player] and signs[player].board == board then
				build(player)
			end
		end)
		board.Parent = gui
		signs[player] = { board = board, scale = scale, head = head, tick = tick }
	end

	local function watch(player: Player)
		local waiting = false
		local function later()
			if not waiting then
				waiting = true
				task.defer(function()
					waiting = false
					if player.Parent == Players then
						build(player)
					end
				end)
			end
		end
		local function arrive(character: Model)
			character:WaitForChild("Head", 10)
			later()
			character.ChildAdded:Connect(function(child)
				if child.Name == "Head" or child:IsA("Humanoid") then
					later()
				end
			end)
		end
		for _, name in ipairs(watched) do
			player:GetAttributeChangedSignal(name):Connect(later)
		end
		player.CharacterAdded:Connect(arrive)
		if player.Character then
			arrive(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(drop)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(watch, player)
	end

	local clock, due = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		due += dt
		if due < 1 / 24 then
			return
		end
		due = 0
		local camera = workspace.CurrentCamera
		local view = camera.ViewportSize
		-- Plates shrink with distance and on small screens, and the letters stay crisp.
		local screen = math.clamp(math.min(view.X / 900, view.Y / 620), 0.55, 1.05)
		for _, sign in pairs(signs) do
			local away = (sign.head.Position - camera.CFrame.Position).Magnitude
			local size = math.floor(math.clamp(17 / math.max(away, 1), 0.3, 1) * screen * 40 + 0.5) / 40
			if sign.scale.Scale ~= size then
				sign.scale.Scale = size
			end
			if sign.tick and away < 90 and not app.settings.reduce then
				sign.tick(clock)
			end
		end
	end)
end

return Plate
