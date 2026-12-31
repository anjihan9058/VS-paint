--!strict
-- Run through BakeCrests.mjs from the repository root. Only RGBA buffers go into dist/.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox") :: any

-- These modules use engine types, which Lune only provides through a library.
local function open(name: string, needs: any): any
	local source = fs.readFile("src/shared/" .. name .. ".luau")
	local world: any = {
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
	}
	world.require = function(path: string)
		return assert(needs[path], "Unexpected module " .. path)
	end
	return luau.load(source, { debugName = name, environment = world })()
end

local Stencil = open("Stencil", {})
local Crests = open(
	"Crests",
	{ ["./Stencil"] = Stencil, ["./FunCrests"] = open("FunCrests", {}), ["./KidCrests"] = open("KidCrests", {}) }
)
local dir = "dist/crests/"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end

for id, crest in pairs(Crests.all) do
	local sheet = Stencil.new(Crests.width, Crests.height, 1.5)
	crest.paint(sheet)
	local rgba = Stencil.pixels(sheet)
	fs.writeFile(dir .. id .. ".rgba", buffer.tostring(rgba))
	print(id)
end
