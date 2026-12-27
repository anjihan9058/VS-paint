--!strict
-- Idle motion for the plaza. It runs only on this client, so nothing is replicated per frame.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Scenery = {}

function Scenery.start(app: any)
	local parts: { BasePart } = {}
	local homes: { CFrame } = {}
	local kinds: { string } = {}
	local phases: { number } = {}
	local refreshAt = 0
	local clock = 0

	-- Tagged parts can stream in late, so the list is rebuilt now and then.
	local function collect()
		table.clear(parts)
		table.clear(homes)
		table.clear(kinds)
		table.clear(phases)
		for _, object in ipairs(CollectionService:GetTagged("HalfDrawMotion")) do
			local home = object:GetAttribute("Home")
			if object:IsA("BasePart") and typeof(home) == "CFrame" then
				table.insert(parts, object)
				table.insert(homes, home)
				table.insert(kinds, tostring(object:GetAttribute("Motion")))
				table.insert(phases, tonumber(object:GetAttribute("Phase")) or 0)
			end
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		local phase = app.state.state
		if app.settings.reduce or (phase ~= "Lobby" and phase ~= "Queued") then
			return
		end
		clock += dt
		if clock >= refreshAt then
			refreshAt = clock + 4
			collect()
		end
		local frames: { CFrame } = table.create(#parts)
		for i, home in ipairs(homes) do
			local t = clock + phases[i]
			if kinds[i] == "drift" then
				frames[i] = home * CFrame.new(math.sin(t * 0.06) * 26, math.sin(t * 0.4) * 0.6, 0)
			elseif kinds[i] == "spin" then
				frames[i] = home * CFrame.new(0, math.sin(t * 1.7) * 0.35, 0) * CFrame.Angles(0, t * 0.9, 0)
			elseif kinds[i] == "sway" then
				frames[i] = home * CFrame.Angles(0, 0, math.sin(t * 1.3) * 0.12)
			else
				frames[i] = home * CFrame.new(0, math.abs(math.sin(t * 2.1)) * 0.28, 0)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Scenery
