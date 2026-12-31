--!strict
-- Looking at another player in the plaza: what they wear, where it comes from, and a way to try it on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local UI = require(script.Parent.UI)
local Art = require(script.Parent.PassArt)
local Plate = require(script.Parent.PlateController)
local Stage = require(script.Parent.Stage)
local Peek = {}
local reach = 11

local function outfitOf(player: Player): (any, { any })
	local worn: any = { Rank = player:GetAttribute("Rank"), Flag = player:GetAttribute("Flag") }
	local list = {}
	for _, kind in ipairs(Catalog.kinds) do
		local attribute = (Catalog.worn :: any)[kind]
		local id = attribute and player:GetAttribute(attribute)
		local item = id and Catalog.byId[id]
		if item then
			worn[attribute] = id
			table.insert(list, item)
		end
	end
	return worn, list
end

local function rowFor(app: any, id: string): any
	for _, row in ipairs(app.profile.shop.items) do
		if row.id == id then
			return row
		end
	end
	return nil
end

-- How the viewer could get the same thing.
local function origin(app: any, item: any): string
	local row = rowFor(app, item.id)
	if row and row.own then
		return "나도 가지고 있어요"
	elseif item.cost then
		return item.cost .. "코인"
	elseif item.pass then
		return "상점 특별 아이템"
	elseif item.rank then
		return if item.rank == "champion" then "이번 주 추천 1등만" else "명예의 전당 작가만"
	end
	return item.hint
end

function Peek.mount(app: any): any
	local who = app.peeked :: Player
	local worn, list = outfitOf(who)
	local wide = app.w >= 600
	local panel, w, h = UI.modal(
		app,
		who.DisplayName,
		if wide then 660 else 430,
		if wide then 430 else 330 + math.max(2, #list) * 70,
		app.close,
		UI.sky
	)
	local stageW = if wide then math.floor(w * 0.4) else w - 24
	local stageH = if wide then h - 84 else math.floor(math.min(236, h * 0.42))
	local tint = if list[1] then list[1].tint else "CDB4FF"
	local stage = UI.box(panel, 12, 72, stageW, stageH, Stage.soft(tint), 18)
	stage.ClipsDescendants = true
	local glow = math.min(stageW, stageH) * 0.9
	UI.box(stage, (stageW - glow) / 2, (stageH - glow) / 2, glow, glow, UI.white, glow / 2).BackgroundTransparency =
		0.55
	local top = math.floor(stageH * 0.24)
	local look = table.clone(worn)
	look.Trail = nil
	local turn = Stage.figure(stage, 0, top, stageW, stageH - top, look, who, 0.4)
	local root = UI.box(stage, 0, 0, 330, 124, nil)
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.fromOffset(stageW / 2, top + 20)
	local scale = Instance.new("UIScale")
	scale.Scale = math.min(0.95, stageW / 310, (top + 18) / (if worn.Rank then 120 else 78))
	scale.Parent = root
	local shine = Plate.paint(root, who.DisplayName, worn)

	local x = if wide then stageW + 24 else 12
	local y = if wide then 72 else 72 + stageH + 10
	local room = w - x - 12
	local shelf = UI.scroll(panel, x, y, room, h - y - 68, #list * 70 + 4)
	for i, item in ipairs(list) do
		local line = UI.box(shelf, 3, (i - 1) * 70 + 3, room - 8, 63, UI.white, 14)
		UI.outline(line, 2)
		local art = UI.box(line, 6, 6, 70, 51, Stage.soft(item.tint), 10)
		art.ClipsDescendants = true
		if item.kind == "title" or item.kind == "plaza" then
			-- Lettering would be too small here. The real plate is shown above the figure.
			UI.mark(art, Stage.marks[item.kind], 22, 12, 27)
		else
			Stage.picture(app, art, item, who.DisplayName, 2, 2, 66, 47)
		end
		local row = rowFor(app, item.id)
		local lend = row and not row.own and (item.cost or item.pass)
		local span = if lend then 82 else 0
		UI.text(line, item.label, 86, 9, room - 106 - span, 24, 17, nil, true)
		UI.text(line, origin(app, item), 86, 33, room - 106 - span, 20, 14, UI.muted, true)
		if lend then
			UI.button(line, "입어보기", room - 8 - span, 9, 74, 44, UI.mint, function()
				app.send("TryOn", item.id)
			end)
		end
	end
	if #list == 0 then
		UI.text(shelf, "아직 꾸미지 않은 화가예요.", 0, 20, room, 30, 17, UI.muted)
	end
	UI.button(panel, "상점 둘러보기", x, h - 60, room, 48, UI.gold, function()
		app.open("shop", if list[1] then list[1].id else nil)
	end, "shop")
	local begun = os.clock()
	return {
		cleanup = Art.release,
		tick = function()
			if who.Parent ~= Players then
				app.close()
			elseif not app.settings.reduce then
				local t = os.clock() - begun
				turn(0.4 + t * 0.5)
				if shine then
					shine(t)
				end
			end
		end,
	}
end

function Peek.start(app: any)
	local me = Players.LocalPlayer
	-- The prompt rides on its own part. Inside a character it would be destroyed along with it.
	local spot = Instance.new("Part")
	spot.Name = "PeekSpot"
	spot.Size = Vector3.new(0.2, 0.2, 0.2)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.Parent = workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Peek"
	prompt.ActionText = "구경하기"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.MaxActivationDistance = reach + 2
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Enabled = false
	prompt.Parent = spot
	local near: Player? = nil
	local target: BasePart? = nil

	local function look(player: Player)
		if app.state.state == "Lobby" and app.page == "lobby" and player ~= me then
			app.open("peek", player)
		end
	end
	prompt.Triggered:Connect(function()
		if near then
			look(near)
		end
	end)

	-- Clicking or tapping a character works from anywhere in view. Costume parts ignore rays, bodies do not.
	local function pick(ray: Ray): boolean
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 90)
		local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		local player = model and Players:GetPlayerFromCharacter(model)
		if player then
			look(player)
		end
		return player ~= nil
	end
	UserInputService.InputBegan:Connect(function(input, handled)
		if not handled and input.UserInputType == Enum.UserInputType.MouseButton1 then
			pick(workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y))
		end
	end)
	-- A tap, unlike a touch, never starts a camera drag.
	UserInputService.TouchTapInWorld:Connect(function(at, handled)
		-- The docs do not say whether the top bar is included, so both readings are tried.
		local camera = workspace.CurrentCamera
		if not handled and not pick(camera:ViewportPointToRay(at.X, at.Y)) then
			pick(camera:ScreenPointToRay(at.X, at.Y))
		end
	end)

	-- One prompt follows whoever stands closest and wears something from the shop.
	local due = 0
	RunService.Heartbeat:Connect(function(dt)
		if target and target.Parent then
			spot.Position = target.Position
		end
		due += dt
		if due < 0.25 then
			return
		end
		due = 0
		local body = me.Character
		local span = reach
		near, target = nil, nil
		if body and app.state.state == "Lobby" and app.page == "lobby" then
			local from = body:GetPivot().Position
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if player ~= me and root and root:IsA("BasePart") then
					local away = (root.Position - from).Magnitude
					if away < span and #select(2, outfitOf(player)) > 0 then
						near, target, span = player, root, away
					end
				end
			end
		end
		if near then
			prompt.ObjectText = near.DisplayName
		end
		prompt.Enabled = near ~= nil
	end)
end

return Peek
