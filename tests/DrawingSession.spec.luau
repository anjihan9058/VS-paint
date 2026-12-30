--!strict
local Session = require("../src/client/DrawingSession")
local Service = require("../src/server/CanvasService")
local Ink = require("../src/shared/Ink")

return function()
	local rights = { fine = false, paint = false }
	local slot = Service.new(4, rights, 0)
	local now = 0
	local doc: any
	local function send(kind, id, seq, ops)
		assert(id == "draw")
		if kind == "StrokeBatch" then
			local err = Service.receive(slot, now, 45, seq, ops)
			assert(err == "", err)
			doc.ack(slot.seq, err)
		else
			assert(kind == "SetReady" and Service.setReady(slot, seq, ops))
			doc.update({ ready = seq })
		end
	end
	doc = Session.new({ id = "draw", mode = 4, rights = rights, deadline = 45 }, send, error)
	doc.resize(1)
	doc.select("eraser")
	doc.resize(24)
	doc.select("eraser")
	assert(#doc.pending == 0 and #doc.board.undo == 0)
	local sky = Ink.rgb(10, 158, 240)
	doc.setColor(sky)
	assert(doc.tool == "pen" and doc.size == 1)
	doc.select("eraser")
	assert(doc.size == 24)
	doc.select("picker")
	doc.setColor(sky)
	assert(doc.tool == "pen")
	doc.start(16383)
	doc.finish()
	doc.select("picker")
	doc.pick(16383)
	assert(doc.color == sky and doc.tool == "pen")
	doc.select("move")
	doc.setColor(sky)
	assert(doc.tool == "pen")
	doc.layer("add", 1)
	for i, tool in ipairs({ "line", "box", "ellipse", "star" }) do
		doc.select(tool)
		doc.resize(i + 1)
		doc.setColor(Ink.rgb(60 * i, 11 * i, 220))
		doc.alpha = 100 + i
		local before = buffer.tostring(doc.board.pixels)
		local pending = #doc.pending
		doc.start(0)
		doc.drag(12225)
		doc.drag(16383)
		local preview = buffer.tostring(doc.preview())
		assert(before ~= preview and #doc.pending == pending)
		assert(before == buffer.tostring(doc.board.pixels))
		doc.finish()
		assert(buffer.tostring(doc.board.pixels) == preview and #doc.pending == pending + 1)
		doc.history("undo")
		assert(buffer.tostring(doc.board.pixels) == before)
		doc.history("redo")
		assert(buffer.tostring(doc.board.pixels) == preview)
		now += 1
		doc.step(now, 45 - now)
	end
	doc.select("fill")
	doc.start(64 * 128 + 44)
	doc.select("marker")
	doc.start(123)
	doc.drag(700)
	doc.finish()
	doc.layer("copy", 2)
	doc.layer("toggle", 1)
	doc.complete()
	for _ = 1, 12 do
		now += 1
		doc.step(now, 45 - now)
	end
	assert(doc.ready and slot.ready and #doc.recent <= 6)
	assert(buffer.tostring(slot.board.pixels) == buffer.tostring(doc.board.pixels))
	assert(slot.board.active == 3 and #slot.board.layers == 3 and not slot.board.layers[1].visible)
end
