--!strict
-- Pictures for particles and ribbons, painted once on the device.
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Stencil = require(Shared.Stencil)
local Sparks = {}
local V2 = Vector2.new
-- Phones and tablets get fewer particles.
local small = game:GetService("UserInputService").TouchEnabled

-- Runs a drawing in small slices, so frames keep coming while it paints.
function Sparks.pacer(): () -> ()
	local begun = os.clock()
	return function()
		if os.clock() - begun > 0.004 then
			task.wait()
			begun = os.clock()
		end
	end
end

-- Turns a finished sheet into a picture that costs no editable memory. Yields.
function Sparks.fromPixels(size: Vector2, pixels: buffer): Content?
	local image: EditableImage? = nil
	local ok, content = pcall(function(): any
		local canvas = AssetService:CreateEditableImage({ Size = size })
		if not canvas then
			return nil
		end
		image = canvas
		canvas:WritePixelsBuffer(Vector2.zero, size, pixels)
		local _, still = AssetService:CreateDataModelContentAsync(Content.fromObject(canvas))
		return still
	end)
	if image then
		image:Destroy()
	end
	return if ok and content and content.SourceType ~= Enum.ContentSourceType.None then content else nil
end

function Sparks.picture(sheet: Stencil.Sheet): Content?
	return Sparks.fromPixels(V2(sheet.w, sheet.h), Stencil.pixels(sheet))
end

local white = { "FFFFFF" }
local drawings: { [string]: (Stencil.Sheet) -> () } = {
	glint = function(s)
		Stencil.haze(s, 0, 0, 22, 22, "FFFFFF", 0.5)
		Stencil.poly(s, Stencil.star(0, 0, 4, 31, 0.12), { fill = white })
	end,
	star = function(s)
		Stencil.haze(s, 0, 0, 31, 31, "FFFFFF", 0.4)
		Stencil.poly(s, Stencil.star(0, 0, 5, 20, 0.5), { fill = white }, 1)
	end,
	soft = function(s)
		Stencil.haze(s, 0, 0, 31, 31, "FFFFFF", 0.8)
	end,
	drop = function(s)
		Stencil.oval(s, 0, 0, 22, 22, { fill = { "FFFFFF", "D5D5E5" } })
		Stencil.oval(s, -4, -4, 6, 5, { fill = white })
	end,
	flame = function(s)
		local shape = Stencil.bend({ V2(0, -15), V2(6, -4), V2(8, 5), V2(0, 14), V2(-8, 5), V2(-4, -3) }, 5, true)
		Stencil.haze(s, 0, 3, 28, 28, "FFFFFF", 0.4)
		Stencil.poly(s, shape, { fill = white })
	end,
	shard = function(s)
		Stencil.poly(s, { V2(0, -15), V2(5, -2), V2(0, 15), V2(-5, -2) }, { fill = { "FFFFFF", "C8C8E8" } })
	end,
}
local made: { [string]: Content } = {}
local ready, busy = false, false

-- Paints all six. Yields the first time.
function Sparks.prepare()
	while busy do
		task.wait()
	end
	if ready then
		return
	end
	busy = true
	for name, draw in pairs(drawings) do
		local sheet = Stencil.new(32, 32, 2, Sparks.pacer())
		draw(sheet)
		local content = Sparks.picture(sheet)
		if content then
			made[name] = content
		end
	end
	ready, busy = true, false
end

function Sparks.look(name: string): Content?
	return made[name]
end

function Sparks.emit(host: BasePart, spark: any, scale: number)
	local e = Instance.new("ParticleEmitter")
	local content = made[spark.look]
	if content then
		(e :: any).TextureContent = content
	else
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	end
	e.Color = ColorSequence.new(Color3.fromHex(spark.tones[1]), Color3.fromHex(spark.tones[2]))
	e.Rate = if small then spark.rate * 0.6 else spark.rate
	e.Lifetime = NumberRange.new(spark.life * 0.6, spark.life * 1.2)
	e.Speed = NumberRange.new(spark.speed * 0.6, spark.speed)
	e.Acceleration = Vector3.new(0, spark.rise or 0, 0)
	e.LockedToPart = spark.locked == true
	e.LightEmission = if spark.look == "drop" then 0.1 else 0.55
	e.LightInfluence = 0
	local size = spark.size * scale
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if spark.look == "drop" then size else 0),
		NumberSequenceKeypoint.new(0.35, size, size * 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	if spark.look == "soft" then
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})
	elseif spark.look == "shard" then
		e.RotSpeed = NumberRange.new(-120, 120)
	end
	if spark.look ~= "flame" and spark.look ~= "drop" then
		e.Rotation = NumberRange.new(-20, 20)
	end
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(24, 24)
	e.Parent = host
end

return Sparks
