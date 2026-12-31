--!strict
-- Puts a costume on a character model on this client and returns the function that takes it off.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Wardrobe = require(Shared.Wardrobe)
local Meshes = require(script.Parent.Meshes)
local Dress = {}

-- Older accessories only say where they attach.
local spots = {
	HatAttachment = "Hat",
	HairAttachment = "Hair",
	FaceFrontAttachment = "Face",
	FaceCenterAttachment = "Face",
	BodyBackAttachment = "Back",
}

local function spotOf(accessory: Accessory): string
	local kind = accessory.AccessoryType.Name
	local handle = accessory:FindFirstChild("Handle")
	if kind == "Unknown" and handle then
		for name, spot in pairs(spots) do
			if handle:FindFirstChild(name) then
				return spot
			end
		end
	end
	return kind
end

-- `far` picks the lighter meshes for people in the distance.
function Dress.put(body: Model, outfit: string?, pack: string?, aura: string?, far: boolean?): () -> ()
	local undo: { () -> () } = {}
	-- Remembers what the avatar looked like. Anything the server changes later stays as the server set it.
	local function set(object: any, property: string, value: any)
		local ok, old = pcall(function()
			local before = object[property]
			object[property] = value
			return before
		end)
		if ok then
			local now = object[property]
			table.insert(undo, function()
				if object[property] == now then
					object[property] = old
				end
			end)
		end
	end
	local function bare(object: Instance)
		for _, skin in ipairs(object:GetChildren()) do
			if skin:IsA("SurfaceAppearance") then
				skin.Parent = nil
				table.insert(undo, function()
					skin.Parent = object
				end)
			end
		end
	end
	local statue = outfit ~= nil and Wardrobe.statue[outfit] == true
	local function tint(p: BasePart, hex: string)
		bare(p)
		set(p, "Color", Color3.fromHex(hex))
		if statue then
			set(p, "Material", Enum.Material.Metal)
		end
		if p:IsA("MeshPart") then
			set(p, "TextureID", "")
		end
		local mesh = p:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			set(mesh, "TextureId", "")
		end
	end
	local function hide(accessory: Instance)
		for _, piece in ipairs(accessory:GetDescendants()) do
			if piece:IsA("BasePart") or piece:IsA("Decal") then
				set(piece, "Transparency", 1)
			elseif piece:IsA("ParticleEmitter") or piece:IsA("Light") or piece:IsA("Trail") or piece:IsA("Beam") then
				set(piece, "Enabled", false)
			end
		end
	end

	-- A sculpted costume replaces the whole body below the head.
	local covered = Meshes.sculpted(outfit, far)
	local hides = outfit and Wardrobe.hides[outfit]
	local sleeves, trousers = Wardrobe.paint(outfit, "arm", 1), Wardrobe.paint(outfit, "leg", 1)
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("BasePart") then
			local kind, side = Wardrobe.kind(child.Name)
			if covered and kind and kind ~= "head" then
				set(child, "Transparency", 1)
			end
			local hex = kind and not covered and Wardrobe.paint(outfit, kind, side)
			if hex then
				tint(child, hex)
			end
		elseif child:IsA("Shirt") and sleeves then
			set(child, "ShirtTemplate", "")
		elseif child:IsA("ShirtGraphic") and sleeves then
			set(child, "Graphic", "")
		elseif child:IsA("Pants") and trousers then
			set(child, "PantsTemplate", "")
		elseif child:IsA("Accessory") then
			local spot = spotOf(child)
			if spot == "Back" then
				if Wardrobe.has(pack) then
					hide(child)
				end
			elseif hides == "all" or (hides == "hat" and spot == "Hat") then
				hide(child)
			elseif statue then
				for _, piece in ipairs(child:GetDescendants()) do
					if piece:IsA("BasePart") then
						tint(piece, "FFC83D")
					end
				end
			end
		end
	end

	local rig = Wardrobe.read(body)
	if rig and (Wardrobe.has(outfit) or Wardrobe.has(pack) or Wardrobe.has(aura)) then
		local folder = Instance.new("Model")
		folder.Name = "HalfDrawCostume"
		local function plain(id: string?): string?
			return if Meshes.sculpted(id, far) then nil else id
		end
		Wardrobe.dress(rig, plain(outfit), plain(pack), folder, plain(aura))
		Meshes.wear(rig, { outfit, pack, aura } :: any, folder, far)
		folder.Parent = body
		table.insert(undo, function()
			folder:Destroy()
		end)
	end
	return function()
		for i = #undo, 1, -1 do
			pcall(undo[i])
		end
		table.clear(undo)
	end
end

return Dress
