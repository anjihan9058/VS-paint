--!strict
-- Network-independent document state survives device rotation and GUI reconstruction.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Canvas = if shared then require(shared.Canvas) else require("../shared/Canvas")
local Validate = if shared then require(shared.StrokeValidation) else require("../shared/StrokeValidation")
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Session = {}

function Session.new(packet: any, send: (string, ...any) -> (), toast: (string) -> ()): any
	local h = if packet.mode == 2 then 128 else 64
	local doc: any = {
		id = packet.id,
		deadline = packet.deadline,
		rights = packet.rights,
		unit = if packet.rights.fine then 1 else 2,
		tool = "pen",
		size = 2,
		color = 2,
		grid = false,
		zoom = false,
		panX = 0.5,
		panY = 0.5,
		page = 1,
		picked = false,
		seq = 0,
		board = Canvas.new(h),
		accepted = Canvas.new(h),
		pending = {},
		flight = nil,
		nextAt = 0,
		lock = false,
		ready = false,
		request = nil,
		dirty = true,
	}

	local function command(cmd: any)
		Canvas.apply(doc.board, cmd, doc.unit)
		table.insert(doc.pending, cmd)
		doc.dirty = true
	end

	-- Copy a colour already on this sheet, then return to the pen.
	function doc.pick(point: number)
		if doc.lock or doc.board.brush then
			return
		end
		doc.color = buffer.readu8(doc.board.pixels, point)
		doc.tool = "pen"
		doc.picked = true
	end

	function doc.clear()
		if doc.lock or #doc.pending > 128 then
			return
		end
		doc.finish()
		command({ kind = "clear" })
	end

	function doc.start(point: number)
		if doc.tool == "picker" then
			doc.pick(point)
			return
		end
		if doc.lock or doc.board.brush or #doc.pending > 128 then
			return
		end
		if doc.tool == "fill" then
			command({ kind = "fill", color = doc.color, points = { point } })
		else
			command({ kind = "start", tool = doc.tool, size = doc.size, color = doc.color, points = { point } })
		end
	end

	function doc.drag(point: number)
		if doc.lock or not doc.board.brush or point == doc.board.brush.last or #doc.pending > 128 then
			return
		end
		local prev = doc.pending[#doc.pending]
		if prev and prev.kind == "drag" and #prev.points < 4 then
			table.insert(prev.points, point)
			Canvas.apply(doc.board, { kind = "drag", points = { point } }, doc.unit)
			doc.dirty = true
		else
			command({ kind = "drag", points = { point } })
		end
	end

	function doc.finish()
		if doc.board.brush then
			command({ kind = "finish" })
		end
	end

	function doc.history(kind: string)
		if doc.lock or #doc.pending > 128 then
			return
		end
		doc.finish()
		if #doc.board[kind] > 0 then
			command({ kind = kind })
		end
	end

	function doc.complete()
		if doc.request ~= nil then
			return
		end
		doc.finish()
		doc.request = not doc.ready
		doc.lock = true
		doc.readyAt = 0
	end

	function doc.update(packetNow: any)
		doc.ready = packetNow.ready
		if doc.ready == doc.request then
			doc.request = nil
		end
		doc.lock = doc.ready or doc.request ~= nil
	end

	function doc.ack(seq: number, reason: string)
		local current = doc.flight
		if not current then
			return
		end
		if seq == current.seq and (reason == "" or reason == "duplicate") then
			for _, op in ipairs(current.ops) do
				Canvas.apply(doc.accepted, op, doc.unit)
			end
			doc.seq = seq
			doc.flight = nil
		elseif reason == "slow" then
			current.retryAt = os.clock() + 0.4
		elseif reason ~= "" and reason ~= "duplicate" and seq == doc.seq then
			-- The server rejected the entire batch. Return to the acknowledged document, including history.
			doc.board = Canvas.clone(doc.accepted)
			doc.flight = nil
			table.clear(doc.pending)
			doc.request = nil
			doc.lock = doc.ready
			doc.dirty = true
			doc.finish()
			toast("서버가 확인한 마지막 획으로 돌아갔어요.")
		end
	end

	function doc.step(clock: number, secondsLeft: number)
		if secondsLeft <= 0 then
			doc.lock = true
			return
		end
		if doc.flight then
			if clock >= doc.flight.retryAt then
				doc.flight.retryAt = clock + 1
				send("StrokeBatch", doc.id, doc.flight.seq, doc.flight.ops)
			end
			return
		end
		if #doc.pending == 0 then
			if doc.request ~= nil and clock >= doc.readyAt then
				doc.readyAt = clock + 1
				send("SetReady", doc.id, doc.request, doc.seq)
			end
			return
		end
		if clock < doc.nextAt and secondsLeft > 0.2 and doc.request == nil then
			return
		end
		local ops = {}
		for i = 1, math.min(12, #doc.pending) do
			table.insert(ops, doc.pending[i])
			if not Validate.batch(doc.accepted, doc.rights, ops) then
				table.remove(ops)
				break
			end
		end
		if #ops == 0 then
			doc.board = Canvas.clone(doc.accepted)
			table.clear(doc.pending)
			doc.finish()
			doc.dirty = true
			toast("마지막 획을 다시 그려 주세요.")
			return
		end
		for _ = 1, #ops do
			table.remove(doc.pending, 1)
		end
		doc.nextAt = clock + Config.Flush
		doc.flight = { seq = doc.seq + 1, retryAt = clock + 1, ops = ops }
		send("StrokeBatch", doc.id, doc.seq + 1, ops)
	end

	return doc
end

return Session
