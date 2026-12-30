--!strict
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Canvas = if shared then require(shared.Canvas) else require("../shared/Canvas")
local Validate = if shared then require(shared.StrokeValidation) else require("../shared/StrokeValidation")
local Service = {}

function Service.new(_mode: number, rights: any, now: number)
	return {
		board = Canvas.new(),
		rights = table.clone(rights),
		seq = 0,
		ready = false,
		budget = 900000,
		last = now,
		activity = 0,
		moved = false,
	}
end

function Service.receive(slot: any, now: number, deadline: number, seq: any, batch: any): string
	if now >= deadline or slot.ready then
		return "closed"
	end
	if not Validate.integer(seq, 1, 10000) then
		return "sequence"
	end
	if seq <= slot.seq then
		return "duplicate"
	end
	if seq ~= slot.seq + 1 then
		return "sequence"
	end
	local ok, reason, cost = Validate.batch(slot.board, slot.rights, batch)
	if not ok then
		return reason
	end
	slot.budget = math.min(900000, slot.budget + math.max(0, now - slot.last) * 650000)
	slot.last = now
	if cost > slot.budget then
		return "slow"
	end
	slot.budget -= cost
	for _, command in ipairs(batch) do
		if command.kind == "drag" or command.kind == "start" or command.kind == "shape" then
			local previous = if slot.board.brush then slot.board.brush.last else command.points[1]
			for _, point in ipairs(command.points) do
				if previous ~= point then
					slot.moved = true
				end
			end
		end
		Canvas.apply(slot.board, command)
		if command.kind == "finish" or command.kind == "fill" or command.kind == "shape" then
			slot.activity += 1
		end
	end
	slot.seq = seq
	return ""
end

function Service.setReady(slot: any, ready: any, after: any): boolean
	if type(ready) ~= "boolean" or slot.seq ~= after or slot.board.brush ~= nil then
		return false
	end
	slot.ready = ready
	return true
end

function Service.eligible(slot: any): boolean
	if not slot.moved and slot.activity < 2 then
		return false
	end
	local pixels = slot.board.pixels
	-- A painted background is valid. A single solid colour (including white) is not.
	local first = buffer.readu32(pixels, 0)
	local ink, varied = 0, false
	for offset = 0, buffer.len(pixels) - 4, 4 do
		local color = buffer.readu32(pixels, offset)
		if color ~= first then
			varied = true
		end
		if color ~= 0xFFFFFFFF then
			ink += 1
		end
		if ink >= 12 and varied then
			return true
		end
	end
	return false
end

return table.freeze(Service)
