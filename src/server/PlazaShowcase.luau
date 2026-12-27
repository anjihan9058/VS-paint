--!strict
-- Turntables with today's costumes. Visitors try them on right here, and the set changes every day.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Wardrobe = require(Shared.Wardrobe)
local Build = require(script.Parent.Build)
local Rules = require(script.Parent.HonorRules)
local Showcase = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local Material = Enum.Material
local part, disc, ball = Build.part, Build.disc, Build.ball
local ink, gold = "34304F", "FFC845"
local bulbs = { "FFE9A6", "FFFFFF" }

type Stand = { x: number, z: number, height: number, scale: number }
local stands: { Stand } = {
	{ x = 0, z = -2.2, height = 2, scale = 1.35 },
	{ x = -6.1, z = 1.2, height = 1.1, scale = 1.15 },
	{ x = 6.1, z = 1.2, height = 1.1, scale = 1.15 },
}
local shown: { string } = {}
local plates: { TextLabel } = {}
local prompts: { ProximityPrompt } = {}
local tops: { Part } = {}
local figures: { Model } = {}
local origin = C(0, 0, 0)

local function dress(day: number)
	for i, id in ipairs(Catalog.featured(day)) do
		local item = Catalog.byId[id]
		local stand = stands[i]
		local base = origin * C(stand.x, 0.95 + stand.height + 0.42, stand.z)
		if figures[i] then
			figures[i]:Destroy()
		end
		local model = Instance.new("Model")
		model.Name = "ShowFigure"
		-- One anchored turntable carries the whole figure, so clients turn a single part.
		local pivot = Build.hidden("Turntable", V(0.4, 0.4, 0.4), base)
		pivot.Parent = model
		Build.animate(pivot, "show", i * 1.7)
		local gear = item.kind == "gear"
		local facing = base * CFrame.Angles(0, if gear then rad(-35) else math.pi, 0)
		local outfit = if gear then nil else id
		local rig = Wardrobe.mannequin(facing, stand.scale, outfit, model, pivot)
		Wardrobe.dress(rig, outfit, if gear then id else nil, model)
		-- Clients flap wings and wag tails on tagged figures.
		CollectionService:AddTag(model, "HalfDrawFigure")
		model.Parent = Build.root
		figures[i] = model
		shown[i] = id
		plates[i].Text = item.label
		prompts[i].ObjectText = item.label
		tops[i].Color = Color3.fromHex(item.tint)
	end
end

local function theatre()
	disc("ShowFoot", origin * C(0, 0.1, 0), 21.4, 0.9, ink, true)
	disc("ShowDeck", origin * C(0, 0.5, 0), 20.6, 0.9, "E9DCFF", true)
	for i = 0, 7 do
		local turn = CFrame.Angles(0, (i + 0.5) * math.pi / 4, 0)
		local tint = if i % 2 == 0 then "B48CF2" else "CDB4FF"
		Build.slice("ShowRay", origin * C(0, 0.52, 0) * turn, 1.6, 9.4, math.pi / 4 - 0.05, 0.9, tint)
	end
	Build.ring("ShowRim", origin * C(0, 0.6, 0), 9.9, 0.7, 0.5, 30, { gold, "FFE08A" }, false, Material.Metal)
	-- Folded curtain behind the figures, open towards the plaza.
	for i = -8, 8 do
		local turn = CFrame.Angles(0, math.pi + rad(i * 11), 0)
		local tint = if i % 2 == 0 then "7A5AD6" else "9474EA"
		local fold = if i % 2 == 0 then 0 else 0.35
		local spot = origin * turn
		part("Curtain", V(2, 12.4, 0.7), spot * C(0, 7, 9.5 + fold), tint, true, Material.Fabric)
		part("CurtainHem", V(2.04, 0.6, 0.9), spot * C(0, 1.4, 9.5 + fold), gold, false, Material.Fabric)
		-- Scalloped valance.
		part("Valance", V(2.06, 2, 1.3), spot * C(0, 12.9, 9.35), "5F43B4", false, Material.Fabric)
		disc("ValanceDrop", spot * C(0, 11.9, 9.35) * CFrame.Angles(rad(90), 0, 0), 2, 1.3, "5F43B4")
		part("ValanceTrim", V(2.08, 0.4, 1.5), spot * C(0, 14, 9.35), gold, false, Material.Metal)
	end
	for _, side in ipairs({ -1, 1 }) do
		local post = origin * CFrame.Angles(0, math.pi + side * rad(97), 0) * C(0, 0.9, 9.4)
		Build.pencil(post, gold, 1.5, 14.6)
	end
	-- Marquee with running bulbs.
	local sign = origin * C(0, 17.4, -8.4)
	part("ShowSignEdge", V(18, 5, 1.6), sign, ink)
	local face = part("ShowSign", V(16.6, 3.7, 0.3), sign * C(0, 0, 0.8), "7A5AD6")
	Build.label(face, Build.back, "오늘의 꾸미기", "FFFFFF", 0.08)
	local rear = part("ShowSign", V(16.6, 3.7, 0.3), sign * C(0, 0, -0.8), "7A5AD6")
	Build.label(rear, Enum.NormalId.Front, "오늘의 꾸미기", "FFFFFF", 0.08)
	for i = 0, 12 do
		for _, y in ipairs({ -1, 1 }) do
			local bulb = ball("ShowBulb", sign * C(-8.4 + i * 1.4, y * 2.16, 0.9), 0.5, bulbs[i % 2 + 1], Material.Neon)
			bulb.CastShadow = false
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		Build.animate(
			part(
				"ShowStar",
				V(1.9, 1.9, 0.6),
				sign * C(side * 10.4, 0.4, 0) * CFrame.Angles(0, 0, rad(45)),
				gold,
				false,
				Material.Neon
			),
			"sway",
			side * 2
		)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFE7C2")
	glow.Range = 24
	glow.Brightness = 1.1
	glow.Parent = Build.hidden("ShowLight", V(1, 1, 1), origin * C(0, 10, 2))
end

function Showcase.build(base: CFrame, try: (Player, string) -> ())
	origin = base
	theatre()
	for i, stand in ipairs(stands) do
		local spot = base * C(stand.x, 0.95, stand.z)
		disc("StandFoot", spot * C(0, stand.height / 2, 0), 6, stand.height, ink, true)
		disc("StandBand", spot * C(0, stand.height - 0.35, 0), 6.15, 0.3, gold, false, Material.Metal)
		local halo = disc("StandGlow", spot * C(0, stand.height + 0.06, 0), 5.9, 0.12, "FFF6DC", false, Material.Neon)
		halo.CastShadow = false
		tops[i] = disc("StandTop", spot * C(0, stand.height + 0.2, 0), 5.3, 0.4, "FFFFFF", true)
		-- Name card leaning on the stand.
		local lean = spot * C(0, stand.height * 0.45 + 0.35, 3.25) * CFrame.Angles(rad(-14), 0, 0)
		part("ShowCardEdge", V(5.4, 1.9, 0.3), lean, gold, false, Material.Metal)
		local card = part("ShowCard", V(5, 1.5, 0.12), lean * C(0, 0, 0.18), ink)
		plates[i] = Build.label(card, Build.back, "", "FFFFFF", 0.08)
		local lamp = Instance.new("SpotLight")
		lamp.Color = Color3.fromHex("FFF1D0")
		lamp.Face = Enum.NormalId.Top
		lamp.Angle = 80
		lamp.Range = 14
		lamp.Brightness = 1.2
		lamp.Parent = Build.hidden("StandLamp", V(1, 0.2, 1), spot * C(0, stand.height + 0.2, 2.6))
		Build.spray(Build.hidden("ShowSparkle", V(4.4, 0.2, 4.4), spot * C(0, stand.height + 0.5, 0)), {
			color = { "FFFFFF", "FFE27A" },
			rate = 5,
			life = { 1.2, 2.2 },
			speed = { 1.5, 3 },
			size = { 0.5, 0 },
			glow = 0.5,
		})
		local anchor = Build.hidden("ShowPrompt", V(1, 1, 1), spot * C(0, 2.6, 3.4))
		prompts[i] = Build.prompt(anchor, "입어보기", 8, function(player)
			try(player, shown[i])
		end)
	end
	local day = Rules.day(os.time())
	dress(day)
	task.spawn(function()
		while true do
			task.wait(30)
			if Rules.day(os.time()) ~= day then
				day = Rules.day(os.time())
				dress(day)
			end
		end
	end)
end

return Showcase
