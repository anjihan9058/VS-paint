--!strict
-- Open an unpublished Rojo build with Studio's RunScript task. Nothing here is synced into a game.
assert(game:GetService("RunService"):IsStudio() and game.GameId == 0 and game.PlaceId == 0, "Expected a local place")
local shared = game:GetService("ReplicatedStorage").HalfDraw
local server = game:GetService("ServerScriptService").HalfDraw
local client = game:GetService("StarterPlayer").StarterPlayerScripts.HalfDraw
assert(server.Bootstrap:IsA("Script") and client.Bootstrap:IsA("LocalScript"), "Missing bootstrap scripts")

local settings = require(server.ServerConfig)
assert(
	not settings.LiveCommerce and not settings.StudioDataStore and not settings.FreeFormReviewed,
	"Use default settings"
)
local Canvas = require(shared.Canvas)
local CanvasMath = require(shared.CanvasMath)
local Codec = require(shared.ArtworkCodec)

for _, mode in ipairs({ 2, 4 }) do
	local pieces = {}
	for slot = 1, mode do
		local region = CanvasMath.region(mode, slot)
		local board = Canvas.new(region.h)
		Canvas.apply(board, { kind = "fill", color = slot + 1, points = { 0 } }, 2)
		pieces[slot] = board.pixels
	end
	local image = CanvasMath.compose(mode, pieces)
	assert(buffer.len(image) == 128 * 128, "Unexpected canvas dimensions")
	for y = 0, 127 do
		for x = 0, 127 do
			local expected = 2 + math.floor(x / 64) + (if mode == 4 then 2 * math.floor(y / 64) else 0)
			assert(buffer.readu8(image, y * 128 + x) == expected, "Region boundary mismatch")
		end
	end
	local decoded = assert(Codec.decode(Codec.encode(image)), "Unable to decode artwork")
	assert(buffer.tostring(decoded) == buffer.tostring(image), "Codec changed pixel data")
	print("HALFDRAW_STUDIO_COMPOSE", mode)
end

print("HALFDRAW_STUDIO_OK", #shared:GetChildren() + #server:GetChildren() + #client:GetChildren())
