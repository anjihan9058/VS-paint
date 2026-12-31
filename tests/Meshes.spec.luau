--!strict
-- Costume meshes share a small memory budget. Many requests at once must not leave costumes plain for good.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task = require("@lune/task")
local roblox = require("@lune/roblox") :: any

local function open(room: number): (any, any)
	local state = { taken = 0, most = 0, now = 0, room = room, tries = 0 }
	local assets: any = {}
	function assets.CreateEditableMesh(): any
		state.tries += 1
		if state.taken >= state.room then
			return nil
		end
		state.taken += 1
		state.most = math.max(state.most, state.taken)
		local mesh: any = {}
		function mesh.BatchAdd(_, _, list: { any }): { any }
			return list
		end
		function mesh.BatchSetFaceAttributes() end
		function mesh.Destroy()
			state.taken -= 1
		end
		return mesh
	end
	function assets.CreateDataModelContentAsync(): (any, any)
		task.wait()
		return nil, { SourceType = "Object" }
	end
	function assets.CreateMeshPartAsync(): any
		task.wait()
		return {}
	end
	local function piece(): any
		return { host = "torso", material = "matte", clay = { verts = { 1 }, tones = { 1 }, tris = { 1, 1, 1 } } }
	end
	local build = {}
	for _, id in ipairs({ "a", "b", "c", "d", "e", "f" }) do
		build[id] = function()
			return { piece(), piece() }
		end
	end
	local parent = { Sparks = "Sparks" }
	local modules: any = {
		Sculpt = {
			setDetail = function() end,
			join = function() end,
			centre = function()
				return 0, 0
			end,
		},
		Showpieces = { build = build, sparks = {}, ribbons = {} },
		Wardrobe = {},
		Sparks = { prepare = function() end },
	}
	local shared = { Sculpt = "Sculpt", Showpieces = "Showpieces", Wardrobe = "Wardrobe" }
	local world: any = {
		Color3 = roblox.Color3,
		Enum = setmetatable({}, {
			__index = function()
				return setmetatable({}, {
					__index = function(_, name)
						return name
					end,
				})
			end,
		}),
		Content = {
			fromObject = function(mesh)
				return mesh
			end,
		},
		game = {
			GetService = function(_, name)
				return if name == "AssetService"
					then assets
					else {
						WaitForChild = function()
							return shared
						end,
					}
			end,
		},
		script = { Parent = parent },
		task = {
			wait = function(seconds: number?)
				state.now += seconds or 0
				task.wait()
			end,
		},
		os = {
			clock = function()
				return state.now
			end,
		},
		warn = function() end,
		require = function(name: string)
			return assert(modules[name], name)
		end,
	}
	local source = fs.readFile("src/client/Meshes.luau")
	return luau.load(source, { debugName = "Meshes", environment = world })(), state
end

return function()
	local names = { "a", "b", "c", "d", "e", "f" }
	-- A shop page asks for everything together, some of it twice.
	local Meshes, state = open(1)
	local left = 0
	for _, id in ipairs({ "a", "b", "c", "d", "e", "f", "a", "b" }) do
		left += 1
		task.spawn(function()
			Meshes.prepare(id)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	for _, id in ipairs(names) do
		assert(Meshes.sculpted(id), id)
	end
	assert(state.most == 1 and state.taken == 0 and state.tries == 12)
	assert(Meshes.again(names) == nil)

	-- A page that was closed meanwhile does not hold up the others.
	state.tries = 0
	Meshes.prepare("a", true, function()
		return false
	end)
	assert(state.tries == 0 and not Meshes.sculpted("a", true))

	-- Something else has the memory for a while: plain for now, and sculpted at the next try.
	state.room = 0
	Meshes.prepare("b", true)
	assert(not Meshes.sculpted("b", true) and Meshes.ready("b", true))
	local soon = assert(Meshes.again({ "b" }, true))
	assert(soon > 0 and not Meshes.ready("c", true))
	state.now += soon + 0.1
	state.room = 1
	assert(not Meshes.ready("b", true))
	Meshes.prepare("b", true)
	assert(Meshes.sculpted("b", true) and Meshes.again({ "b" }, true) == nil)

	-- Where meshes are not allowed at all, it stops trying.
	Meshes, state = open(0)
	for _, id in ipairs({ "a", "b", "c" }) do
		Meshes.prepare(id)
	end
	state.tries = 0
	Meshes.prepare("d")
	assert(state.tries == 0 and Meshes.ready("d") and Meshes.again(names) == nil)
end
