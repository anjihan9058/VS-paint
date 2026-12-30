--!strict
local Session = require("../src/client/DrawingSession")
local Service = require("../src/server/CanvasService")

return function()
	local rights = { fine = true, paint = true }
	local slot = Service.new(2, rights, 0)
	local now = 0
	local doc: any
	local dropped = false
	local retries = 0
	local function send(name, _key, seq, ops)
		if name == "StrokeBatch" then
			local err = Service.receive(slot, now, 35, seq, ops)
			if dropped then
				if err == "duplicate" then
					retries += 1
				end
				doc.ack(slot.seq, err)
			else
				dropped = true
			end
		elseif name == "SetReady" then
			assert(Service.setReady(slot, seq, ops))
			doc.update({ ready = seq })
		end
	end
	doc = Session.new({ id = "demo", mode = 2, rights = rights, deadline = 35 }, send, error)
	doc.size = 8
	doc.tool = "diamond"
	doc.start(0)
	doc.step(now, 35)
	for i = 1, 80 do
		doc.drag(i * 128 + i % 128)
	end
	doc.finish()
	doc.complete()
	for i = 1, 40 do
		now = i / 8
		doc.step(now, 35 - now)
	end
	assert(retries == 1 and doc.ready and slot.ready)
	assert(buffer.tostring(slot.board.pixels) == buffer.tostring(doc.board.pixels))
	assert(#slot.board.undo == 1)
	doc.complete()
	doc.step(6, 29)
	assert(not slot.ready and not doc.lock)
	doc.history("undo")
	doc.step(7, 28)
	assert(buffer.tostring(slot.board.pixels) == buffer.tostring(doc.board.pixels))

	-- A rejected continuation must restore the accepted prefix, close the open
	-- brush on both ends and discard speculative changes to the layer stack.
	local notices = 0
	slot = Service.new(2, rights, 0)
	now = 8
	local reject = false
	local function unreliable(name, id, seq, ops)
		if reject then
			assert(name == "StrokeBatch" and id == "recovery")
			reject = false
			doc.ack(slot.seq, "region")
		else
			send(name, id, seq, ops)
		end
	end
	doc = Session.new({ id = "recovery", mode = 2, rights = rights, deadline = 35 }, unreliable, function()
		notices += 1
	end)
	doc.alpha = 127
	doc.start(0)
	doc.drag(65)
	doc.step(now, 35 - now)
	assert(slot.board.brush and doc.accepted.brush)
	local prefix = buffer.tostring(slot.board.pixels)
	doc.drag(16383)
	doc.finish()
	doc.layer("copy", 1)
	doc.complete()
	reject = true
	now += 0.2
	doc.step(now, 35 - now)
	assert(notices == 1 and not doc.lock and not doc.board.brush)
	assert(#doc.board.layers == 1 and buffer.tostring(doc.board.pixels) == prefix)
	now += 0.2
	doc.step(now, 35 - now)
	assert(not slot.board.brush and #slot.board.undo == 1 and buffer.tostring(slot.board.pixels) == prefix)
	doc.history("undo")
	now += 0.2
	doc.step(now, 35 - now)
	assert(buffer.tostring(slot.board.pixels) == buffer.tostring(doc.board.pixels))

	-- A shape still held near timeout gets one final commit. A later touch
	-- release or an expired frame must never duplicate it.
	doc.select("star")
	doc.start(3)
	doc.drag(15072)
	local preview = buffer.tostring(doc.preview())
	now = 34.5
	doc.step(now, 35 - now)
	assert(doc.shape and #slot.board.undo == 0)
	now = 34.7
	doc.step(now, 35 - now)
	assert(not doc.shape and buffer.tostring(slot.board.pixels) == preview)
	local last = slot.seq
	doc.finish()
	doc.step(35, 0)
	doc.start(77)
	assert(doc.lock and not doc.shape and #doc.pending == 0)
	assert(slot.seq == last and #slot.board.undo == 1 and notices == 1)
end
