--!strict
-- Four columns, ten rows in numeric order, starting at the first story.
local fs = require("@lune/fs")
local Artist = require("../src/shared/BotArtist")
local Story = require("../src/shared/StorySketches")
local seed = 348
local function random(): number
	seed = seed * 16807 % 2147483647
	return seed / 2147483647
end
local width = 4 * 264
local height = math.ceil((Story.last - Story.first + 1) / 4) * 136
local sheet = buffer.create(width * height * 4)
for topic = Story.first, Story.last do
	local index = topic - Story.first
	local x, y = index % 4 * 264 + 4, math.floor(index / 4) * 136 + 4
	for side = 1, 2 do
		local tile = Artist.quizTile(topic, side, random)
		for j = 0, 127 do
			buffer.copy(sheet, ((y + j) * width + x + (side - 1) * 128) * 4, tile, j * 512, 512)
			if j % 8 < 4 then
				buffer.writeu32(sheet, ((y + j) * width + x + 128) * 4, 0xFF937F82)
			end
		end
	end
end
if not fs.isDir("dist") then
	fs.writeDir("dist")
end
fs.writeFile("dist/stories.rgba", buffer.tostring(sheet))
print("RGBA", width, height)
