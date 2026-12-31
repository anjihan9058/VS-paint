--!strict
-- Builds every sculpted showpiece and checks that the engine could accept it.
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
	-- ShowBlocks only names materials.
	world.Enum = roblox.Enum
	world.require = function(path: string)
		return assert(needs[path], "Unexpected module " .. path)
	end
	return luau.load(source, { debugName = name, environment = world })()
end

return function()
	local Sculpt = open("Sculpt", {})
	local Kit = open("ShowKit", { ["./Sculpt"] = Sculpt })
	local Fun = open("Funpieces", { ["./Sculpt"] = Sculpt, ["./ShowKit"] = Kit })
	local parts = { ["./Sculpt"] = Sculpt, ["./ShowKit"] = Kit }
	local Show = open("Showpieces", {
		["./Sculpt"] = Sculpt,
		["./ShowKit"] = Kit,
		["./Funpieces"] = Fun,
		["./Dragons"] = open("Dragons", parts),
		["./Kidpieces"] = open("Kidpieces", parts),
	})
	local hosts = { "torso", "head", "above", "back", "floor", "arm", "cuff", "hand", "leg", "shin", "foot" }
	local materials = { "matte", "glow", "metal", "glass", "gem", "wet" }
	for _, detail in ipairs({ 1, 0.5 }) do
		Sculpt.setDetail(detail)
		for id, build in pairs(Show.build) do
			local pieces = build()
			assert(#pieces > 0, id)
			for _, piece in ipairs(pieces) do
				local clay = piece.clay
				assert(table.find(hosts, piece.host) and table.find(materials, piece.material), id)
				-- Moving pieces need a pivot, or they would turn around nothing.
				assert(piece.motion == nil or piece.pivot, id)
				assert(#clay.verts == #clay.tones and #clay.tris > 0 and #clay.tris % 3 == 0, id)
				-- Limits of one mesh.
				assert(#clay.verts <= 60000 and #clay.tris / 3 <= 20000, id)
				for _, corner in ipairs(clay.tris) do
					assert(clay.verts[corner], id)
				end
				for _, spot in ipairs(clay.verts) do
					assert(spot.X == spot.X and spot.Y == spot.Y and spot.Z == spot.Z and spot.Magnitude < 40, id)
				end
			end
		end
	end
	Sculpt.setDetail(1)

	-- Particles and ribbons belong to a design that exists.
	for _, list in ipairs({ Show.sparks, Show.ribbons }) do
		for id in pairs(list) do
			assert(Show.build[id], id)
		end
	end

	local Stencil = open("Stencil", {})
	local Crests = open(
		"Crests",
		{ ["./Stencil"] = Stencil, ["./FunCrests"] = open("FunCrests", {}), ["./KidCrests"] = open("KidCrests", {}) }
	)
	local Blocks = open("ShowBlocks", {})
	local Catalog = require("../src/shared/Catalog")
	for id in pairs(Show.build) do
		local item = assert(Catalog.byId[id], id)
		assert(Catalog.worn[item.kind] and not item.cost and not item.pass, id)
		-- Games without mesh permission show the plain version, so every design needs one.
		assert(Blocks.outfits[id] or Blocks.gear[id] or Blocks.auras[id], id)
		assert(item.kind ~= "outfit" or Blocks.paints[id], id)
	end
	-- A stand-in kit runs every plain builder and rejects broken sizes.
	local plain: any
	plain = setmetatable({}, {
		__index = function(_, shape)
			return function(...)
				for _, value in ipairs({ ... }) do
					if typeof(value) == "Vector3" then
						assert(value.Magnitude == value.Magnitude and value.Magnitude < 40, shape)
					end
				end
				return plain
			end
		end,
	})
	for _, list in ipairs({ Blocks.outfits, Blocks.gear, Blocks.auras }) do
		for _, build in pairs(list) do
			build(plain, plain, { limbs = {} }, function() end)
		end
	end
	local count = 0
	for id, crest in pairs(Crests.all) do
		local item = assert(Catalog.byId[id], id)
		local baked = fs.readFile("src/client/CrestArt/" .. id .. ".txt")
		assert(#baked > 0 and string.match(baked, "^[%w+/=]+%s*$"), id)
		assert(item.kind == "title" and not item.cost and not item.pass, id)
		local sheet = Stencil.new(Crests.width, Crests.height, 0.5)
		crest.paint(sheet)
		local pixels = Stencil.pixels(sheet)
		assert(buffer.len(pixels) == sheet.w * sheet.h * 4, id)
		-- Something is painted in the middle, where the letters go.
		assert(buffer.readu8(pixels, (sheet.h // 2 * sheet.w + sheet.w // 2) * 4 + 3) > 200, id)
		count += 1
	end
	assert(count == 27)
end
