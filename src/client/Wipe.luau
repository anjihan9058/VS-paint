--!strict
-- A sheet of star paper torn down the middle. Its halves part to open the next page.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.UI)
local Effects = require(script.Parent.Effects)
local Wipe = {}

function Wipe.play(gui: Instance)
	local old = gui:FindFirstChild("Wipe")
	if old then
		old:Destroy()
	end
	local cover = Instance.new("Frame")
	cover.Name = "Wipe"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundTransparency = 1
	cover.ZIndex = 90
	cover.Parent = gui
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local halves = {}
	for i = 1, 2 do
		local half = UI.box(cover, 0, 0, 1, 1, if i == 1 then UI.warm else UI.paper)
		half.Name = "Half"
		half.ClipsDescendants = true
		half.AnchorPoint = Vector2.new(2 - i, 0)
		-- Taller and wider than the safe area, so a notch never shows the page early.
		half.Position = UDim2.new(0.5, 0, 0, -120)
		half.Size = UDim2.new(0.5, 140, 1, 240)
		UI.outline(half, 3)
		UI.stars(half, view.X / 2 + 140, view.Y + 240, UI.gold, 0.25)
		halves[i] = half
	end
	local seal = UI.box(cover, 0, 0, 104, 104, UI.white, 52)
	seal.AnchorPoint = Vector2.new(0.5, 0.5)
	seal.Position = UDim2.fromScale(0.5, 0.5)
	seal.ZIndex = 3
	UI.outline(seal, 3)
	UI.mark(seal, "cat", 18, 26, 68)
	local scale = Instance.new("UIScale")
	scale.Parent = seal
	task.delay(0.28, function()
		if cover.Parent ~= gui then
			return
		end
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
			:Play()
		local slide = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		for i, half in ipairs(halves) do
			local side = if i == 1 then -1 else 1
			TweenService:Create(half, slide, {
				Position = UDim2.new(0.5 + side * 0.5, side * 150, 0, -120),
				Rotation = side * 3,
			}):Play()
		end
		task.wait(0.52)
		cover:Destroy()
	end)
end

-- Little stars answer every tap outside the drawing sheet.
function Wipe.taps(app: any)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HalfDrawTaps"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 70
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	game:GetService("UserInputService").InputBegan:Connect(function(input, handled)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		-- Walking and turning the camera are presses too, so only taps on the interface sparkle.
		if not handled or app.settings.reduce or app.state.state == "Drawing" then
			return
		end
		local at = Vector2.new(input.Position.X, input.Position.Y) - layer.AbsolutePosition
		Effects.burst(layer, at.X, at.Y, 6, 46)
	end)
end

return Wipe
