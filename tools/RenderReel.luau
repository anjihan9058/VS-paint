--!strict
-- Generate lossless editorial frames from real pen and bucket commands.
-- "lune run tools/RenderReel.luau" checks all drawings and writes final pictures.
-- Add --motion for the 241 RGBA frames and brush trace of each point of view.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Session = require("../src/client/DrawingSession")
local Ink = require("../src/shared/Ink")
local Math = require("../src/shared/CanvasMath")
local Rules = require("../src/shared/TopicRules")
local Topics = require("../src/shared/Topics")
local scenes: any = require("./ReelBoards")
scenes[123] = require("./PromoDance")
local motion = table.find(process.args, "--motion") ~= nil
local dir = "dist/global/"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end

local function at(x: number, y: number): number
	assert(x >= 0 and x <= 127 and y >= 0 and y <= 127, "point outside paper")
	return math.round(y) * 128 + math.round(x)
end

local function record(topic: number, slot: number, paths: { { number } }): buffer
	local steps = {}
	local clock = 0
	for _, line in ipairs(paths) do
		local color, width, x, y = line[1], line[2], line[3], line[4]
		assert(Ink.palette[color] and width >= 0 and width <= Ink.maxSize and #line % 2 == 0)
		assert(width > 0 or #line == 4)
		table.insert(steps, { time = clock, point = at(x, y), width = width, color = color })
		for i = 5, #line, 2 do
			local dx, dy = line[i] - x, line[i + 1] - y
			local length = math.sqrt(dx * dx + dy * dy)
			local count = math.ceil(length / 3)
			for j = 1, count do
				clock += length / count
				table.insert(steps, { time = clock, point = at(x + dx * j / count, y + dy * j / count) })
			end
			x, y = line[i], line[i + 1]
		end
		clock += 2
		table.insert(steps, { time = clock, finish = true })
		clock += if width == 0 then 13 else 5
	end
	local doc: any
	local packet = { id = "reel", mode = #scenes[topic], region = slot, rights = {} }
	doc = Session.new(packet, function(name, _, seq)
		assert(name == "StrokeBatch")
		doc.ack(seq, "")
	end, error)
	local n = 1
	local positions = {}
	local bytes = 128 * 128 * 4
	local movie = if motion then buffer.create(bytes * 241) else nil
	local tip = { 0, 0, 0, 0 }
	for frame = 0, 240 do
		while steps[n] and steps[n].time <= clock * frame / 240 do
			local op = steps[n]
			if op.finish then
				doc.finish()
			else
				if op.width then
					doc.select(if op.width == 0 then "fill" else "pen")
					doc.setColor(Ink.palette[op.color])
					if op.width > 0 then
						doc.resize(op.width)
					end
					doc.start(op.point)
				else
					doc.drag(op.point)
				end
				tip = {
					op.point % 128,
					math.floor(op.point / 128),
					doc.color,
					if doc.tool == "fill" then 0 else doc.size,
				}
			end
			n += 1
		end
		doc.step(frame, Rules.seconds(topic) * (1 - frame / 241))
		if movie then
			buffer.copy(movie, frame * bytes, doc.board.pixels)
			table.insert(positions, tip)
		end
	end
	assert(n == #steps + 1 and not doc.flight and #doc.pending == 0)
	assert(buffer.tostring(doc.accepted.pixels) == buffer.tostring(doc.board.pixels), "unacknowledged brush")
	if movie then
		local file = dir .. topic .. "-" .. slot
		fs.writeFile(file .. ".rgba", buffer.tostring(movie))
		fs.writeFile(file .. ".json", serde.encode("json", positions))
	end
	return doc.board.pixels
end

for topic, drawings in pairs(scenes) do
	local mode = #drawings
	assert(Topics[topic] and (mode == 2 or mode == 4) and Rules.fits(topic, mode))
	local pieces = {}
	for slot, paths in ipairs(drawings) do
		pieces[slot] = record(topic, slot, paths)
	end
	local picture = Math.compose(mode, pieces)
	for slot, tile in ipairs(pieces) do
		assert(buffer.tostring(tile) == buffer.tostring(Math.crop(picture, mode, slot)), "changed join")
	end
	fs.writeFile(dir .. topic .. "-full.rgba", buffer.tostring(picture))
	print(topic, mode, Rules.seconds(topic), buffer.len(picture))
end
