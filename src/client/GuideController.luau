--!strict
local T = require(script.Parent.Locale).text
-- Points the way to a round: a sign on each portal and on the quiz board, and paw prints that light up towards it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UI = require(script.Parent.UI)
local Guide = {}

-- Close to a portal the join prompt takes over, and the sign would cover the avatar.
local near = 26
local stepTime = 0.14

local function sign(anchor: BasePart, parent: Instance): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "StartSign"
	gui.Adornee = anchor
	gui.Size = UDim2.fromOffset(112, 30)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 170
	gui.ResetOnSpawn = false
	local pill = UI.box(gui, 2, 2, 108, 26, UI.gold, 13)
	UI.outline(pill, 2.5)
	UI.text(pill, tostring(anchor:GetAttribute("Sign") or T("들어가면 시작!")), 4, 0, 100, 26, 14)
	gui.Parent = parent
	return gui
end

function Guide.start(app: any, parent: Instance)
	local signs: { [BasePart]: BillboardGui } = {}
	local lit: { BasePart } = {}
	local step = 0

	local function light(on: boolean)
		for _, paw in ipairs(lit) do
			paw.Material = Enum.Material.SmoothPlastic
		end
		table.clear(lit)
		if not on then
			return
		end
		-- Twelve prints, then a short rest.
		step = (step + 1) % 18
		for _, paw in ipairs(CollectionService:GetTagged("HalfDrawPaw")) do
			local index = paw:GetAttribute("Step")
			if paw:IsA("BasePart") and type(index) == "number" and step - index >= 0 and step - index < 3 then
				paw.Material = Enum.Material.Neon
				table.insert(lit, paw)
			end
		end
	end

	task.spawn(function()
		while true do
			task.wait(stepTime)
			local idle = app.state.state == "Lobby" and app.page == "lobby" and app.root.Visible
			local character = Players.LocalPlayer.Character
			local here = character and character:GetPivot().Position
			for _, anchor in ipairs(CollectionService:GetTagged("HalfDrawStart")) do
				if anchor:IsA("BasePart") then
					local gui = signs[anchor]
					if not gui then
						gui = sign(anchor, parent)
						signs[anchor] = gui
					end
					gui.Enabled = idle and here ~= nil and (here - anchor.Position).Magnitude > near
				end
			end
			light(idle and not app.settings.reduce)
		end
	end)
end

return Guide
