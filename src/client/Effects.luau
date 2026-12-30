--!strict
-- Short GUI flourishes. Every object removes itself, and callers skip them when motion is reduced.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.UI)
local Effects = {}
local rng = Random.new()

local function tween(object: Instance, seconds: number, style: Enum.EasingStyle, way: Enum.EasingDirection, goal: any)
	TweenService:Create(object, TweenInfo.new(seconds, style, way), goal):Play()
end

function Effects.pop(object: GuiObject, from: number)
	local scale = object:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = object
	tween(scale, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
end

function Effects.confetti(parent: GuiObject, x: number, y: number, spread: number)
	local colors = { UI.coral, UI.mint, UI.gold, UI.sky, UI.lilac }
	for i = 1, 44 do
		local bit = UI.box(parent, x, y, rng:NextInteger(6, 11), rng:NextInteger(5, 9), colors[i % #colors + 1], 2)
		bit.Name = "Confetti"
		bit.ZIndex = 30
		bit.Rotation = rng:NextInteger(0, 180)
		local angle = rng:NextNumber(-math.pi, 0)
		local reach = spread * rng:NextNumber(0.35, 1)
		local tx, ty = x + math.cos(angle) * reach, y + math.sin(angle) * reach * 0.8
		local fall = rng:NextNumber(0.9, 1.5)
		tween(bit, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(tx, ty) })
		task.delay(0.36, function()
			tween(bit, fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
				Position = UDim2.fromOffset(tx + rng:NextInteger(-40, 40), ty + spread * 1.1),
				Rotation = bit.Rotation + rng:NextInteger(-420, 420),
				BackgroundTransparency = 1,
			})
		end)
		Debris:AddItem(bit, 2.2)
	end
end

-- Stars and notes that hop out of a point and fade.
function Effects.burst(parent: Instance, x: number, y: number, count: number, reach: number)
	local colors = { UI.gold, UI.pink, UI.sky, UI.orange, UI.mint }
	for i = 1, count do
		local glyph =
			UI.text(parent, if i % 3 == 0 then "♪" else "★", x - 14, y - 14, 28, 28, 22, colors[i % 5 + 1])
		glyph.Name = "Spark"
		glyph.ZIndex = 40
		UI.sticker(glyph, 1.5, UI.white)
		local angle = i / count * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local away = reach * rng:NextNumber(0.7, 1.1)
		tween(glyph, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
			Position = UDim2.fromOffset(x - 14 + math.cos(angle) * away, y - 14 + math.sin(angle) * away),
			Rotation = rng:NextInteger(-50, 50),
		})
		task.delay(0.25, function()
			local edge = glyph:FindFirstChildOfClass("UIStroke")
			tween(glyph, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { TextTransparency = 1 })
			if edge then
				tween(edge, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Transparency = 1 })
			end
		end)
		Debris:AddItem(glyph, 0.7)
	end
end

function Effects.emoji(parent: GuiObject, emoji: string, x: number, y: number)
	local drift = rng:NextInteger(-34, 34)
	local label = UI.text(parent, emoji, x - 22 + drift / 2, y, 44, 44, 38)
	label.Name = "Reaction"
	label.ZIndex = 31
	tween(label, 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
		Position = UDim2.fromOffset(x - 22 + drift, y - 150),
		TextTransparency = 1,
	})
	Debris:AddItem(label, 1.3)
end

return Effects
