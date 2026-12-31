--!strict
-- Idle motion for the plaza. It runs only on this client, so nothing is replicated per frame.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Scenery = {}

type Mover = { part: BasePart, home: CFrame, kind: string, phase: number, pivot: CFrame, rest: CFrame }

-- Shifts are added in world space, so tilted pieces of one object stay together.
local moves: { [string]: (Mover, number) -> CFrame } = {
	drift = function(m, t)
		return m.home + Vector3.new(math.sin(t * 0.03) * 60, math.sin(t * 0.3) * 1.5, 0)
	end,
	float = function(m, t)
		return m.home + Vector3.new(math.sin(t * 0.11) * 14, math.sin(t * 0.5) * 3, 0)
	end,
	sway = function(m, t)
		return m.home * CFrame.Angles(0, math.sin(t * 1.1) * 0.16, 0) + Vector3.new(0, math.sin(t * 1.6) * 0.22, 0)
	end,
	bob = function(m, t)
		return m.home * CFrame.Angles(0, 0, math.sin(t * 0.9) * 0.04) + Vector3.new(0, math.sin(t * 1.1) * 0.35, 0)
	end,
	bounce = function(m, t)
		return m.home + Vector3.new(0, math.abs(math.sin(t * 2.1)) * 0.45, 0)
	end,
	-- A drop of paint climbs out of the floor, wobbles, and pops at the top. It starts out of sight below the floor.
	rise = function(m, t)
		local up = (t * 0.13) % 1
		return m.home + Vector3.new(math.sin(t * 1.3) * 0.6, up * 19, math.cos(t * 1.1) * 0.4)
	end,
	-- The rest turn around a shared pivot. `rest` is the piece's place relative to it.
	spin = function(m, t)
		return m.pivot * CFrame.Angles(0, 0, t * 0.9) * m.rest
	end,
	turn = function(m, t)
		return m.pivot * CFrame.new(0, math.sin(t * 1.2) * 0.5, 0) * CFrame.Angles(0, t * 0.7, 0) * m.rest
	end,
	orbit = function(m, t)
		return m.pivot * CFrame.Angles(0, t * 0.22, 0) * CFrame.new(0, math.sin(t * 0.8) * 2.4, 0) * m.rest
	end,
	-- Turntables of the showcase. Figures are welded to the moving part.
	show = function(m, t)
		return m.home * CFrame.Angles(0, t * 0.55, 0)
	end,
	flapLeft = function(m, t)
		local wander = Vector3.new(math.sin(t * 0.7) * 3, math.sin(t * 1.9) * 0.8, math.cos(t * 0.5) * 3)
		return (m.pivot + wander) * CFrame.Angles(0, t * 0.7, 0) * CFrame.Angles(0, 0, math.sin(t * 14) * 0.9) * m.rest
	end,
	flapRight = function(m, t)
		local wander = Vector3.new(math.sin(t * 0.7) * 3, math.sin(t * 1.9) * 0.8, math.cos(t * 0.5) * 3)
		return (m.pivot + wander) * CFrame.Angles(0, t * 0.7, 0) * CFrame.Angles(0, 0, -math.sin(t * 14) * 0.9) * m.rest
	end,
}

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
				local pivot = object:GetAttribute("Pivot")
				local centre = if typeof(pivot) == "CFrame" then pivot else home
				table.insert(movers, {
					part = object,
					home = home,
					kind = tostring(object:GetAttribute("Motion")),
					phase = tonumber(object:GetAttribute("Phase")) or 0,
					pivot = centre,
					rest = centre:Inverse() * home,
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
		for _, mover in ipairs(movers) do
			local frame = (moves[mover.kind] or moves.bounce)(mover, clock + mover.phase)
			if mover.kind == "show" then
				-- Setting CFrame carries welded parts along. A bulk move is only for single parts.
				mover.part.CFrame = frame
			else
				table.insert(parts, mover.part)
				table.insert(frames, frame)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Scenery
