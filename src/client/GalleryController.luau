--!strict
-- Plays sample drawings on the plaza canvases. Pictures are generated locally from the bot sketches,
-- so no player's artwork is shown here. Only the quiz board shows approved work, see QuizBoardController.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Artist = require(Shared.BotArtist)
local Topics = require(script.Parent.Locale).topics
local Renderer = require(script.Parent.CanvasRenderer)
local UI = require(script.Parent.UI)
local Gallery = {}
local rng = Random.new()

local function random(): number
	return rng:NextNumber()
end

local function screen(app: any, sheet: BasePart, gui: Instance)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Canvas"
	surface.Adornee = sheet
	surface.Face = Enum.NormalId.Back
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = if sheet.Size.X > 10 then 22 else 44
	surface.LightInfluence = 0
	surface.ClipsDescendants = true
	surface.ResetOnSpawn = false
	surface.MaxDistance = 220
	surface.Parent = gui
	local size = sheet.Size.X * surface.PixelsPerStud
	local halves = {}
	for slot = 1, 2 do
		local half = UI.box(surface, (slot - 1) * size / 2, 0, size / 2, size, UI.white)
		halves[slot] = { frame = half, image = Renderer.new(half, 64, 128, app.settings.fallback) }
	end
	local seam = UI.box(surface, size / 2 - 1, 0, 3, size, UI.ink)
	seam.BackgroundTransparency = 0.7
	seam.ZIndex = 3
	local caption = UI.box(surface, size * 0.27, size * 0.88, size * 0.46, size * 0.09, UI.ink, size * 0.03)
	caption.ZIndex = 4
	local name = UI.text(caption, "", 6, 0, size * 0.46 - 12, size * 0.09, math.floor(size * 0.062), UI.gold)
	UI.wrap(name, math.max(12, math.floor(size * 0.062)))
	return function(topic: number, split: boolean)
		local calm = app.settings.reduce or not split
		if not calm then
			for slot, half in ipairs(halves) do
				local away = UDim2.fromOffset(if slot == 1 then -size * 0.52 else size * 1.02, 0)
				TweenService:Create(half.frame, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = away,
				}):Play()
			end
			task.wait(0.55)
		end
		for slot, half in ipairs(halves) do
			half.image.write(Artist.draw(topic, 2, slot, random))
			if not calm then
				TweenService
					:Create(half.frame, TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
						Position = UDim2.fromOffset((slot - 1) * size / 2, 0),
					})
					:Play()
			end
		end
		name.AutoLocalize = false
		name.Text = Topics[topic]
	end
end

function Gallery.start(app: any, gui: Instance)
	local started: { [Instance]: boolean } = {}
	local deck: { number } = {}
	-- Deal every theme once before repeating any of them.
	local function nextTopic(): number
		if #deck == 0 then
			for i = 1, #Topics do
				deck[i] = i
			end
		end
		local pick = rng:NextInteger(1, #deck)
		return table.remove(deck, pick) :: number
	end
	local function add(sheet: Instance)
		if started[sheet] or not sheet:IsA("BasePart") then
			return
		end
		started[sheet] = true
		local split = sheet:GetAttribute("Show") == "split"
		local show = screen(app, sheet, gui)
		show(nextTopic(), false)
		task.spawn(function()
			while sheet.Parent do
				task.wait(if split then 6 else rng:NextNumber(11, 17))
				local phase = app.state.state
				if phase == "Lobby" or phase == "Queued" then
					show(nextTopic(), split)
				end
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("HalfDrawCanvas"):Connect(add)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawCanvas")) do
		task.spawn(add, sheet)
	end
end

return Gallery
