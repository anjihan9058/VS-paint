--!strict
-- Idle motion for the plaza. It runs only on this client, so nothing is replicated per frame.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Scenery = {}

type Mover = { part: BasePart, home: CFrame, kind: string, phase: number }

function Scenery.start(app: any)
	local movers: { Mover } = {}
	local refreshAt = 0
	local clock = 0

	-- Tagged parts can stream in late, so the list is rebuilt now and then.
	local function collect()
		table.clear(movers)
		for _, object in ipairs(CollectionService:GetTagged("HalfDrawMotion")) do
			local home = object:GetAttribute("Home")
			if object:IsA("BasePart") and typeof(home) == "CFrame" then
				table.insert(movers, {
					part = object,
					home = home,
					kind = tostring(object:GetAttribute("Motion")),
					phase = tonumber(object:GetAttribute("Phase")) or 0,
				})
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
		local parts: { BasePart } = {}
		local frames: { CFrame } = {}
		for i, mover in ipairs(movers) do
			local t = clock + mover.phase
			local offset: CFrame
			if mover.kind == "drift" then
				offset = CFrame.new(math.sin(t * 0.03) * 60, math.sin(t * 0.3) * 1.5, 0)
			elseif mover.kind == "float" then
				offset = CFrame.new(math.sin(t * 0.11) * 14, math.sin(t * 0.5) * 3, 0)
			elseif mover.kind == "sway" then
				offset = CFrame.new(0, math.sin(t * 1.6) * 0.22, 0) * CFrame.Angles(0, math.sin(t * 1.1) * 0.16, 0)
			else
				offset = CFrame.new(0, math.abs(math.sin(t * 2.1)) * 0.45, 0)
			end
			parts[i] = mover.part
			frames[i] = mover.home * offset
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Scenery
