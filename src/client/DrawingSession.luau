--!strict
local T = if script
	then require(script.Parent.Locale).text
	else function(text: string)
		return text
	end
-- Network-independent document state survives device rotation and GUI reconstruction.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Canvas = if shared then require(shared.Canvas) else require("../shared/Canvas")
local Validate = if shared then require(shared.StrokeValidation) else require("../shared/StrokeValidation")
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Ink = if shared then require(shared.Ink) else require("../shared/Ink")
local Session = {}
local shapes = { line = true, box = true, ellipse = true, star = true }

function Session.new(packet: any, send: (string, ...any) -> (), toast: (string) -> ()): any
	local doc: any = {
		id = packet.id,
		deadline = packet.deadline,
		rights = packet.rights,
		tool = "pen",
		size = 4,
		sizes = { pen = 4, eraser = 12, marker = 9, diamond = 6, line = 3, box = 3, ellipse = 3, star = 3 },
		alpha = 255,
		color = Ink.palette[2],
		recent = {},
		tab = "palette",
		revision = 0,
		grid = false,
		zoom = false,
		panX = 0.5,
		panY = 0.5,
		page = 1,
		seq = 0,
		board = Canvas.new(),
		accepted = Canvas.new(),
		pending = {},
		flight = nil,
		nextAt = 0,
		lock = false,
		ready = false,
		request = nil,
		dirty = true,
	}

	local function command(cmd: any)
		Canvas.apply(doc.board, cmd)
		if cmd.kind ~= "drag" and cmd.kind ~= "start" then
			doc.revision += 1
		end
		table.insert(doc.pending, cmd)
		doc.dirty = true
	end

	local function editable(): boolean
		if doc.lock or #doc.pending > 128 then
			return false
		end
		if not doc.board.layers[doc.board.active].visible then
			toast(T("숨긴 레이어예요. 눈을 눌러 켜 주세요."))
			doc.tab = "layers"
			doc.panelOpen = true
			return false
		end
		return true
	end

	function doc.finish()
		if doc.shape then
			command(doc.shape)
			doc.shape = nil
		elseif doc.board.brush then
			command({ kind = "finish" })
		end
	end

	function doc.select(tool: string)
		if doc.lock then
			return
		end
		doc.finish()
		doc.tool = tool
		doc.size = doc.sizes[tool] or doc.sizes.pen
	end

	function doc.resize(size: number)
		if doc.lock or not doc.sizes[doc.tool] then
			return
		end
		doc.size = math.clamp(math.round(size), 1, Ink.maxSize)
		doc.sizes[doc.tool] = doc.size
	end

	function doc.setColor(color: number)
		if doc.lock then
			return
		end
		doc.finish()
		doc.color = color
		if doc.tool == "eraser" or doc.tool == "picker" or doc.tool == "move" then
			doc.select("pen")
		end
	end

	-- Pick the visible, composited colour including translucent layers.
	function doc.pick(point: number)
		if doc.lock or doc.board.brush or doc.shape then
			return
		end
		doc.setColor(buffer.readu32(doc.board.pixels, point * 4) % 0x1000000)
		doc.select("pen")
	end

	function doc.layer(op: string, index: number)
		if doc.lock or #doc.pending > 128 then
			return
		end
		doc.finish()
		command({ kind = "layer", op = op, index = index })
	end

	function doc.clear()
		if not editable() then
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
		if doc.tool == "move" or doc.board.brush or doc.shape or not editable() then
			return
		end
		if doc.tool ~= "eraser" then
			local i = table.find(doc.recent, doc.color)
			if i then
				table.remove(doc.recent, i)
			end
			table.insert(doc.recent, 1, doc.color)
			if #doc.recent > 6 then
				table.remove(doc.recent)
			end
		end
		if doc.tool == "fill" then
			command({ kind = "fill", color = doc.color, alpha = doc.alpha, points = { point } })
		elseif shapes[doc.tool] then
			doc.shape = {
				kind = "shape",
				tool = doc.tool,
				size = doc.size,
				color = doc.color,
				alpha = doc.alpha,
				points = {
					point,
					point,
				},
			}
			doc.dirty = true
		else
			command({
				kind = "start",
				tool = doc.tool,
				size = doc.size,
				color = doc.color,
				alpha = doc.alpha,
				points = {
					point,
				},
			})
		end
	end

	function doc.drag(point: number)
		if doc.lock or #doc.pending > 128 then
			return
		end
		if doc.shape then
			if point ~= doc.shape.points[2] then
				doc.shape.points[2] = point
				doc.dirty = true
			end
			return
		end
		if not doc.board.brush or point == doc.board.brush.last then
			return
		end
		local prev = doc.pending[#doc.pending]
		if prev and prev.kind == "drag" and #prev.points < 4 then
			table.insert(prev.points, point)
			Canvas.apply(doc.board, { kind = "drag", points = { point } })
			doc.dirty = true
		else
			command({ kind = "drag", points = { point } })
		end
	end

	-- A shape is previewed on a private copy. Only the final geometry enters history or the network.
	function doc.preview(): buffer
		if not doc.shape then
			return doc.board.pixels
		end
		local preview = Canvas.clone(doc.board)
		Canvas.apply(preview, doc.shape)
		return preview.pixels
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
				Canvas.apply(doc.accepted, op)
			end
			doc.seq = seq
			doc.flight = nil
		elseif reason == "slow" then
			current.retryAt = os.clock() + 0.4
		elseif reason ~= "" and reason ~= "duplicate" and seq == doc.seq then
			-- The server rejected the entire batch. Return to the acknowledged document, including history.
			doc.board = Canvas.clone(doc.accepted)
			doc.revision += 1
			doc.shape = nil
			doc.flight = nil
			table.clear(doc.pending)
			doc.request = nil
			doc.lock = doc.ready
			doc.dirty = true
			doc.finish()
			toast(T("서버가 확인한 마지막 획으로 돌아갔어요."))
		end
	end

	function doc.step(clock: number, secondsLeft: number)
		if secondsLeft <= 0 then
			doc.lock = true
			return
		end
		if secondsLeft < 0.45 and doc.shape then
			doc.finish()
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
			doc.revision += 1
			doc.shape = nil
			table.clear(doc.pending)
			doc.finish()
			doc.dirty = true
			toast(T("마지막 획을 다시 그려 주세요."))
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
