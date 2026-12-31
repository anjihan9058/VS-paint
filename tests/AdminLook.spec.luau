--!strict
-- Runs the real look service with stand-ins for Roblox: an admin's borrowed look must never reach the profile.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Catalog = require("../src/shared/Catalog")
local Config = require("../src/shared/Config")

local function load(path: string, modules: any, game: any, more: any): any
	local env: any = { game = game, workspace = {}, script = { Parent = {} } }
	for name in pairs(modules) do
		env.script.Parent[name] = name
	end
	env.require = function(name: string)
		return assert(modules[name], name)
	end
	for key, value in pairs(more or {}) do
		env[key] = value
	end
	local chunk = luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = env })
	return chunk()
end

return function()
	local removing: any = nil
	local here: { any } = {}
	local players: any = {
		PlayerRemoving = {
			Connect = function(_: any, fn: any)
				removing = fn
			end,
		},
	}
	function players:GetPlayers()
		return here
	end
	function players:GetUserIdFromNameAsync(name: string)
		assert(name == "Far_Friend", "missing user")
		return 77
	end
	local shared: any = { Catalog = "Catalog", Config = "Config", StrokeValidation = "Validate" }
	local storage: any = {
		WaitForChild = function()
			return shared
		end,
	}
	local game: any = {}
	function game:GetService(name: string)
		return if name == "Players"
			then players
			elseif name == "ReplicatedStorage" then storage
			else {
				IsStudio = function()
					return false
				end,
			}
	end

	local sent: { any } = {}
	local Net = {
		send = function(_: any, name: string, ...: any)
			table.insert(sent, { name, ... })
		end,
	}
	local Look = load("src/server/LookService.luau", { Catalog = Catalog, Config = Config, Network = Net }, game, {
		task = { delay = function() end },
		workspace = {
			GetServerTimeNow = function()
				return 0
			end,
		},
	})
	local attributes: any = {}
	local player: any = { UserId = 5, Name = "Painter", DisplayName = "화가" }
	function player:GetAttribute(name: string)
		return attributes[name]
	end
	function player:SetAttribute(name: string, value: any)
		attributes[name] = value
	end
	local function pick(kind: string, index: number): any
		for _, item in ipairs(Catalog.items) do
			if item.kind == kind then
				index -= 1
				if index == 0 then
					return item
				end
			end
		end
		error("no item")
	end
	local outfit, other, title, frame = pick("outfit", 1), pick("outfit", 2), pick("title", 1), pick("frame", 1)

	-- Two spots at once, over what is really worn, without touching it.
	local equipped = { outfit = other.id }
	Look.wear(player, equipped, {})
	assert(attributes.Outfit == other.id)
	Look.borrow(player, outfit, true)
	Look.borrow(player, title, true)
	Look.borrow(player, frame, true)
	assert(attributes.Outfit == outfit.id and attributes.Title == title.id)
	assert(equipped.outfit == other.id and equipped.title == nil)
	assert(sent[#sent][1] == "AdminState" and sent[#sent][2] == "wear" and sent[#sent][3].frame == frame.id)
	-- A profile refresh that changes nothing keeps the look. Choosing something real ends that spot only.
	Look.wear(player, { outfit = other.id }, {})
	assert(attributes.Outfit == outfit.id)
	Look.wear(player, {}, {})
	assert(attributes.Outfit == nil and attributes.Title == title.id)
	-- Taking off another item of the same kind does nothing.
	Look.borrow(player, pick("title", 2), false)
	assert(attributes.Title == title.id)
	Look.borrow(player, nil, false)
	assert(attributes.Title == nil and next(sent[#sent][3]) == nil)
	-- Leaving forgets everything.
	Look.borrow(player, outfit, true)
	removing(player)
	Look.wear(player, {}, {})
	assert(attributes.Outfit == nil)

	local Admin = load("src/server/AdminService.luau", {
		Catalog = Catalog,
		Validate = {},
		AdminAccess = {},
		Storage = {},
		ProfileRules = {},
		ProfileService = {},
		Economy = {},
	}, game, nil)
	here = { { Name = "Painter", UserId = 5 } }
	assert(Admin.find("@painter") == 5 and Admin.find("Painter") == 5)
	assert(Admin.find("Far_Friend") == 77)
	assert(not Admin.find("nobody_here") and not Admin.find("ab") and not Admin.find("한글이름"))

	-- The permission check stays in front of every admin action, the new one included.
	local source = fs.readFile("src/server/Operations.luau")
	local handler = assert(string.find(source, "local function admin(", 1, true))
	local gate = assert(string.find(source, "Admin.allowed(player)", handler, true))
	assert(gate < assert(string.find(source, 'action == "wear"', handler, true)))
end
