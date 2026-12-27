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
		doc.drag(i * 64 + i % 64)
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
end
