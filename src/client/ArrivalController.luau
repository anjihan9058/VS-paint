--!strict
local T = require(script.Parent.Locale).text
-- The first seconds in the game: a cover while the island loads, then one flight over it to the avatar.
local Input = game:GetService("UserInputService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.UI)
local Lock = require(script.Parent.InputLock)
local Arrival = {}
local player = Players.LocalPlayer

-- Over the sea south-east of the island, then in above the path from the pier.
local from, over, down = Vector3.new(176, 92, 196), Vector3.new(104, 96, 246), Vector3.new(0, 34, 176)
local heart = Vector3.new(0, 16, -70)

-- `t` runs from 0 to 1. `rest` is the view behind the avatar where the flight ends.
function Arrival.view(t: number, rest: CFrame): CFrame
	local s = t * t * (3 - 2 * t)
	local a, b, c = from:Lerp(over, s), over:Lerp(down, s), down:Lerp(rest.Position, s)
	local place = a:Lerp(b, s):Lerp(b:Lerp(c, s), s)
	return CFrame.lookAt(place, heart:Lerp(rest.Position + rest.LookVector * 70, s))
end

-- Orange paint from the left and blue paint from the right meet when the island is ready.
function Arrival.cover(gui: ScreenGui): (Frame, (number, number) -> ())
	local cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = UI.paper
	cover.BorderSizePixel = 0
	cover.Active = true
	cover.Parent = gui
	local w = 300
	local group = UI.box(cover, 0, 0, w, 250)
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.48)
	UI.mark(group, "cat", (w - 136) / 2, 0, 136)
	for i, word in ipairs({ "HALF", "DRAW" }) do
		local logo = UI.text(group, word, (i - 1) * w / 2, 110, w / 2, 56, 46, if i == 1 then UI.coral else UI.sky)
		logo.FontFace = UI.logoFont
		UI.sticker(logo, 4)
	end
	local track = UI.box(group, 20, 178, w - 40, 22, UI.white, 11)
	UI.outline(track, 3)
	local fills: { Frame } = {}
	for i, tint in ipairs({ UI.coral, UI.sky }) do
		local fill = UI.box(track, 0, 0, 1, 1, tint, 11)
		fill.AnchorPoint = Vector2.new(i - 1, 0)
		fill.Position = UDim2.fromScale(i - 1, 0)
		fill.Size = UDim2.fromScale(0.06, 1)
		fills[i] = fill
	end
	UI.text(group, T("섬을 그리고 있어요"), 0, 210, w, 30, 18, UI.muted)
	return cover,
		function(share: number, time: number)
			for _, fill in ipairs(fills) do
				TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromScale(share, 1),
				}):Play()
			end
		end
end

-- The plaza arrives in many small steps for whoever starts the server, so count its pieces.
local function loaded(): boolean
	local plaza = workspace:FindFirstChild("HalfDrawPlaza")
	local character = player.Character
	if not plaza or not character or not character:FindFirstChild("Head") or not game:IsLoaded() then
		return false
	end
	local pieces = tonumber(plaza:GetAttribute("Pieces")) or 0
	return #plaza:GetDescendants() >= pieces * 0.9
end

local function hint(gui: ScreenGui): TextLabel
	local label = UI.text(gui, T("화면을 누르면 바로 시작해요"), 0, 0, 320, 40, 18, UI.white)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -28)
	UI.sticker(label, 3)
	return label
end

-- Newcomers get only the last stretch, from above the footpath, so their first round is not held up.
local shortFlight = 2
local function approach(t: number, rest: CFrame): CFrame
	return Arrival.view(0.55 + t * 0.45, rest)
end

-- Once in the plaza, a newcomer goes straight into a first round for two. Everyone later starts from a portal or a button.
local function firstRound(app: any)
	local began = os.clock()
	while not app.profile and os.clock() - began < 15 do
		task.wait(0.1)
	end
	local profile = app.profile
	if profile and profile.first and profile.playOpen and app.state.state == "Lobby" and app.page == "lobby" then
		app.welcome = true
		app.root.Visible = false
		app.send("QueueJoin", 2)
		-- Keep the start buttons from flashing before the card. A refused join shows them after a second.
		local sent = os.clock()
		while app.state.state == "Lobby" and os.clock() - sent < 1 do
			task.wait()
		end
		app.welcome = app.state.state ~= "Lobby"
	end
	app.root.Visible = true
end

function Arrival.start(app: any)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HalfDrawArrival"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 60
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local cover, fill = Arrival.cover(gui)
	fill(0.4, 3)
	local began = os.clock()
	while not loaded() and os.clock() - began < 20 do
		task.wait(0.15)
	end
	fill(0.5, 0.25)
	task.wait(0.35)
	local first = app.profile ~= nil and app.profile.first == true
	local lift = TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	local rise = TweenService:Create(cover, lift, { Position = UDim2.fromScale(0, -1.05) })
	if app.settings.reduce or app.state.state ~= "Lobby" then
		app.root.Visible = not (first and app.state.state == "Lobby")
		Lock.spawnView()
		rise:Play()
		rise.Completed:Wait()
		gui:Destroy()
		firstRound(app)
		return
	end
	app.root.Visible = false
	local skip: RBXScriptConnection
	local hurry = Lock.fly(if first then shortFlight else 5.5, if first then approach else Arrival.view, function()
		skip:Disconnect()
		gui:Destroy()
		app.root.Visible = not first
		task.spawn(firstRound, app)
	end)
	skip = Input.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.Gamepad1
		then
			hurry()
		end
	end)
	rise:Play()
	rise.Completed:Wait()
	if gui.Parent and not first then
		hint(gui)
	end
end

return Arrival
