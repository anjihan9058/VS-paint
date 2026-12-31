--!strict
-- The quiz plaza beside the lobby floor: a very big sheet of paper on a stage, drawing tables to guess at,
-- and flags and crayons around them. Everything tall stands at the rim, clear of the view of the sheet.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Place = require(Shared.QuizPlaza)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Quiz = {}
-- Who fills the empty desks on this server.
Quiz.names = {} :: { string }
do
	local pool, rng = table.clone(Place.friends), Random.new()
	for i = 1, 3 do
		Quiz.names[i] = table.remove(pool, rng:NextInteger(1, #pool)) :: string
	end
end
local seats: { Seat } = {}
local bots: { Model } = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local part, disc, ball, blob = Build.part, Build.disc, Build.ball, Build.blob
local ink, paper, gold, coral, sky, lilac = "34304F", "FFF4DA", "FFC845", "FF7A59", "5AA9F7", "B48CF2"
local mint, pink = "4FCFAE", "FF8FB8"
local tints = { coral, gold, mint, sky, lilac, pink }

-- A spot on the rim. Zero degrees is the way in and the board stands at 180.
local function rim(base: CFrame, degree: number, far: number): CFrame
	return base * CFrame.Angles(0, rad(degree), 0) * C(0, 0, far)
end

local function ground(base: CFrame)
	local r = Place.radius
	disc("QuizFloor", base * C(0, -1, 0), r * 2, 2, "86CAF8", true)
	-- The lighter middle has the same wavy outline as the lobby floor.
	disc("QuizFloorMiddle", base * C(0, -0.96, 0), r * 2 - 16, 2, "FFE7BE", true)
	for i = 1, 20 do
		local wide = 11 + (i * 5 % 4) * 2.2
		local spot = rim(base, i * 18, r - 8 - wide * 0.3) * C(0, -0.01 + i * 0.0005, 0)
		disc("QuizFloorMiddle", spot, wide, 0.1, "FFE7BE")
	end
	for i = 1, 12 do
		disc("QuizDab", rim(base, i * 137.5, 8 * math.sqrt(i)) * C(0, i * 0.001, 0), 4 + i % 3 * 2, 0.1, "FFF0D3")
	end
	-- A short way over the lawn from the lobby floor.
	part("QuizWay", V(22, 1.4, 12), base * C(0, -0.74, r + 1), "86CAF8", true)
	-- Two low rounded steps in the colours of the lobby kerb, open towards it.
	for _, half in ipairs({ { 24, 180, "4FA5F7", "BFE2FF" }, { 180, 336, "FF8558", "FFC3A6" } }) do
		local function keep(degree: number): boolean
			return degree >= half[1] and degree < half[2]
		end
		Build.ring("QuizKerb", base * C(0, -0.6, 0), r - 0.4, 2.6, 1.5, 48, { half[3] }, true, nil, keep)
		Build.ring("QuizKerb", base * C(0, -0.6, 0), r - 2.6, 1.8, 1, 48, { half[4] }, true, nil, keep)
	end
end

local function board(base: CFrame)
	local b = Place.board
	local face = base * C(0, b.y, b.z)
	-- The stage, with a round step in front.
	part("QuizStage", V(b.w + 9, 1.4, 7), base * C(0, 0.7, b.z - 0.5), lilac, true)
	part("QuizStageTrim", V(b.w + 9.4, 0.4, 7.4), base * C(0, 1.5, b.z - 0.5), gold, true)
	part("QuizFrame", V(b.w + 3.4, b.h + 3.4, 1), face * C(0, 0, -0.9), ink, true)
	part("QuizFrame", V(b.w + 2.2, b.h + 2.2, 1), face * C(0, 0, -0.65), gold, true)
	local sheet = part("QuizSheet", V(b.w, b.h, 0.3), face, paper)
	Build.tag(sheet, "HalfDrawQuizBoard")
	for _, side in ipairs({ -1, 1 }) do
		local foot = base * C(side * (b.w / 2 + 3), 1.4, b.z - 0.6)
		Build.pencil(foot, if side < 0 then sky else coral, 2.6, b.y + b.h / 2)
	end
	local sign = face * C(0, b.h / 2 + 4, -0.4)
	part("QuizSignEdge", V(25, 6.2, 1.2), sign, ink)
	local name = part("QuizSign", V(24, 5.2, 0.3), sign * C(0, 0, 0.62), "7A5AD6")
	Build.label(name, Build.back, "퀴즈 광장", "FFFFFF", 0.08)
	for i = 0, 9 do
		for _, y in ipairs({ -1, 1 }) do
			local tint = if (i + y) % 4 == 1 then "FFFFFF" else "FFE9A6"
			local bulb = ball("QuizBulb", sign * C(-11.7 + i * 2.6, y * 2.7, 0.75), 0.6, tint, Enum.Material.Neon)
			bulb.CastShadow = false
		end
	end
	-- Clients hang a label here that can be read from the arrival mat.
	local anchor = Build.hidden("QuizStart", V(1, 1, 1), face * C(0, b.h / 2 + 9, 0))
	anchor:SetAttribute("Sign", "다 같이 퀴즈!")
	Build.tag(anchor, "HalfDrawStart")
end

-- A question mark jumping out of a tin of paint, one on each side of the board.
local function questions(base: CFrame)
	for _, side in ipairs({ -1, 1 }) do
		local tint = if side < 0 then sky else coral
		local spot = rim(base, 180 - side * 66, Place.radius - 5)
		Props.bucket(spot, tint, 7)
		local mark = Build.pixels(
			"QuizMark",
			C(spot.Position + V(0, 7.6, 0)) * (base - base.Position) * CFrame.Angles(0, rad(-side * 24), 0),
			{ ".####.", "######", "##..##", "...###", "..###.", "..##..", "......", "..##.." },
			1.15,
			{ ["#"] = if side < 0 then gold else pink },
			function()
				return 1.6
			end
		)
		for _, p in ipairs(mark) do
			Build.animate(p, "bounce", if side < 0 then 0 else 0.75)
		end
	end
end

-- A drawing table over a puddle of paint, with a stool that seats whoever walks up to it.
local function desk(base: CFrame, i: number)
	local spot, hex = Place.desks[i], Place.colors[i]
	local here = base * C(spot.x, 0, spot.z)
	here *= CFrame.Angles(0, -rad(Place.turn(i)), 0)
	Props.blot(here * CFrame.Angles(0, i * 1.3, 0), hex, 10)
	disc("QuizStool", here * C(0, 1.75, 0), 2.7, 0.5, hex, true)
	disc("QuizStoolLeg", here * C(0, 0.8, 0), 0.9, 1.6, ink, true)
	local top = here * C(0, 3.5, -3.6)
	part("QuizDesk", V(7, 0.45, 3.4), top, "FFE2B0", true)
	part("QuizDeskEdge", V(7.4, 0.7, 0.4), top * C(0, -0.05, -1.8), hex, true)
	for _, side in ipairs({ -1, 1 }) do
		part("QuizDeskLeg", V(0.5, 3.3, 2.6), top * C(side * 3, -1.8, 0), ink, true)
	end
	-- Paper, and a pot of pencils.
	local sheet = top * C(-0.4, 0.26, 0.2) * CFrame.Angles(0, rad(8 - i * 3), 0)
	part("QuizPaper", V(2.6, 0.08, 1.9), sheet, "FFFDF6").CastShadow = false
	disc("QuizPot", top * C(2.6, 0.75, -0.6), 0.95, 1.1, hex)
	for k = 0, 2 do
		local lean = CFrame.Angles(rad(-8 + k * 8), 0, rad(10 - k * 10))
		Build.pencil(top * C(2.6, 1, -0.6) * lean, tints[(i + k) % #tints + 1], 0.24, 1.5)
	end
	local seat = Instance.new("Seat")
	seat.Name = "QuizSeat"
	seat.Size = V(2.4, 0.3, 2.4)
	seat.CFrame = here * C(0, 2.05, 0)
	seat.Anchored = true
	seat.Transparency = 1
	seat.CanCollide = false
	seat.Parent = Build.root
	seats[i] = seat
	-- Whoever gets up steps back from the stool. Left on top of it, the first step would seat them again.
	local last: Humanoid? = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local human = last
		last = seat.Occupant
		if not human or last then
			return
		end
		task.defer(function()
			local character, body = human.Parent, human.RootPart
			if not character or not character:IsA("Model") or not body or body.Anchored or human.Sit then
				return
			end
			-- Somebody already taken elsewhere, for example by a portal, stays there.
			if human.Health > 0 and (body.Position - seat.Position).Magnitude < 7 then
				character:PivotTo(seat.CFrame * C(0, body.Position.Y - seat.Position.Y, 4))
			end
		end)
	end)
end

-- What sets each bot apart, mostly from behind: that is the side everybody at the other desks sees.
local styles: { any } = {
	-- A yellow hoodie, with a big pencil on the back and a small one behind the ear.
	{
		skin = "F2C49B",
		sleeve = gold,
		top = gold,
		legs = "3F5B9B",
		shoes = "FFFDF6",
		extras = function(at: CFrame)
			disc("Hood", at * C(0, 2.95, 0.42) * CFrame.Angles(rad(-20), 0, 0), 1.5, 0.45, "EDB02F")
			part("Pocket", V(1.2, 0.6, 0.1), at * C(0, 1.5, -0.53), "EDB02F")
			for _, side in ipairs({ -1, 1 }) do
				part("Cord", V(0.09, 0.5, 0.08), at * C(side * 0.25, 2.6, -0.53), "FFFDF6")
			end
			-- Short hair, swept to one side.
			blob("Hair", at * C(0, 3.98, 0.17), V(1.56, 1.16, 1.5), "6B4630")
			part("Hair", V(1.34, 0.75, 0.4), at * C(0, 3.72, 0.5), "6B4630")
			blob("Hair", at * C(0.22, 4.2, -0.42) * CFrame.Angles(0, 0, rad(-16)), V(1.15, 0.42, 0.6), "6B4630")
			blob("Hair", at * C(-0.45, 4.12, -0.38) * CFrame.Angles(0, 0, rad(28)), V(0.6, 0.36, 0.5), "6B4630")
			Build.pencil(at * C(0.76, 3.3, 0.5) * CFrame.Angles(rad(-62), 0, 0), coral, 0.2, 1.2)
			Build.pencil(at * C(0.85, 0.75, 0.78) * CFrame.Angles(0, 0, rad(34)), coral, 0.5, 2.7)
		end,
	},
	-- Pink dungarees over a white shirt, two buns, and a box of crayons for a backpack.
	{
		skin = "B97A50",
		sleeve = "FFFDF6",
		top = "FFFDF6",
		legs = pink,
		shoes = lilac,
		extras = function(at: CFrame)
			part("Bib", V(1.3, 1.2, 0.12), at * C(0, 1.7, -0.53), pink)
			part("Waist", V(2.06, 0.7, 1.08), at * C(0, 1.3, 0), pink)
			for _, side in ipairs({ -1, 1 }) do
				part("Strap", V(0.3, 1, 1.1), at * C(side * 0.6, 2.55, 0), pink)
				ball("Button", at * C(side * 0.5, 2.15, -0.6), 0.2, gold)
				ball("Bun", at * C(side * 0.66, 4.5, 0.22), 0.86, "3B2A4A")
				disc("Ribbon", at * C(side * 0.52, 4.24, 0.2) * CFrame.Angles(0, 0, rad(side * -38)), 0.62, 0.14, coral)
				blob(
					"Hair",
					at * C(side * 0.36, 4.13, -0.42) * CFrame.Angles(0, 0, rad(side * -24)),
					V(0.8, 0.36, 0.5),
					"3B2A4A"
				)
			end
			blob("Hair", at * C(0, 3.98, 0.17), V(1.56, 1.16, 1.5), "3B2A4A")
			part("Hair", V(1.34, 0.8, 0.4), at * C(0, 3.7, 0.5), "3B2A4A")
			part("CrayonBox", V(1.5, 1.5, 0.6), at * C(0, 1.75, 0.82), mint)
			part("CrayonBoxBand", V(1.54, 0.4, 0.64), at * C(0, 1.6, 0.82), "FFF4DA")
			for i, hex in ipairs({ coral, gold, sky }) do
				disc("Crayon", at * C((i - 2) * 0.44, 2.65, 0.82), 0.36, 0.5, hex)
				Build.cone("CrayonTip", at * C((i - 2) * 0.44, 2.9, 0.82), 0.3, 0.12, 0.26, { hex }, 1)
			end
		end,
	},
	-- A painter with a beret and an apron, and a palette on the back.
	{
		skin = "FFDCC0",
		sleeve = "FFFDF6",
		top = "FFFDF6",
		legs = "4A4370",
		shoes = coral,
		extras = function(at: CFrame)
			part("Apron", V(1.6, 1.75, 0.12), at * C(0, 1.95, -0.53), sky)
			part("ApronTie", V(2.06, 0.22, 1.08), at * C(0, 1.5, 0), sky)
			for i, hex in ipairs({ coral, gold, mint }) do
				disc(
					"Dab",
					at * C(i * 0.42 - 0.9, 1.6 + i % 2 * 0.5, -0.6) * CFrame.Angles(rad(90), 0, 0),
					0.32,
					0.06,
					hex
				)
			end
			-- Longer hair, down to the shoulders.
			blob("Hair", at * C(0, 3.9, 0.2), V(1.6, 1.2, 1.5), "F0A54A")
			part("Hair", V(1.46, 1.25, 0.42), at * C(0, 3.42, 0.52), "F0A54A")
			for _, side in ipairs({ -1, 1 }) do
				part("Hair", V(0.24, 1.05, 0.7), at * C(side * 0.7, 3.5, 0.2), "F0A54A")
			end
			blob("Hair", at * C(0, 4.08, -0.4), V(1.2, 0.34, 0.5), "F0A54A")
			blob("Beret", at * C(0.14, 4.42, 0.1) * CFrame.Angles(0, 0, rad(-10)), V(2, 0.62, 1.9), lilac)
			disc("BeretStem", at * C(0.18, 4.78, 0.1), 0.16, 0.24, "7C5BC4")
			disc("Palette", at * C(0, 1.9, 0.62) * CFrame.Angles(rad(90), 0, 0), 1.6, 0.16, "E2B270")
			for i, hex in ipairs({ coral, gold, mint, sky, pink }) do
				local turn = CFrame.Angles(0, 0, rad(i * 62))
				disc("Dab", at * C(0, 1.9, 0.72) * turn * C(0, 0.52, 0) * CFrame.Angles(rad(90), 0, 0), 0.36, 0.08, hex)
			end
		end,
	},
}

-- A blocky avatar on the stool, as tall as a player's, drawing at the desk. They wait where nobody sits.
-- They have a name over the head like everybody else. The resting board tells how empty desks get filled.
local function avatar(i: number)
	local model = Instance.new("Model")
	model.Name = Quiz.names[i]
	local at, look = C(0, 0, 0), styles[i]
	local plaza = Build.root
	Build.root = model
	part("Torso", V(2, 2, 1), at * C(0, 2, 0), look.top)
	local head = part("Head", V(2, 1, 1), at * C(0, 3.63, 0), look.skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = V(1.25, 1.25, 1.25)
	mesh.Parent = head
	for _, side in ipairs({ -1, 1 }) do
		part("Leg", V(0.96, 0.96, 1.7), at * C(side * 0.5, 0.5, -0.6), look.legs)
		part("Shoe", V(0.98, 0.98, 0.5), at * C(side * 0.5, 0.5, -1.7), look.shoes)
		-- The right hand draws, a little higher than the one that holds the paper.
		local arm = at
			* C(side * 1.46, 2.5, -0.1)
			* CFrame.Angles(rad(if side > 0 then -11 else -18), rad(side * 12), 0)
		local known = {}
		for _, p in ipairs(model:GetDescendants()) do
			known[p] = true
		end
		part("Arm", V(0.94, 0.94, 1.9), arm * C(0, 0, -0.6), look.sleeve)
		part("Hand", V(0.92, 0.92, 0.5), arm * C(0, 0, -1.8), look.skin)
		if side > 0 then
			Build.pencil(arm * C(-0.1, 0.8, -1.7) * CFrame.Angles(rad(200), 0, 0), tints[i], 0.2, 1.5)
		end
		for _, p in ipairs(model:GetDescendants()) do
			if not known[p] then
				p:SetAttribute("Limb", if side > 0 then "Right" else "Left")
			end
		end
		blob("Eye", at * C(side * 0.23, 3.7, -0.585), V(0.17, 0.3, 0.1), ink)
		blob("Cheek", at * C(side * 0.38, 3.48, -0.5), V(0.2, 0.12, 0.08), "FF9E8E")
		part("Smile", V(0.16, 0.06, 0.06), at * C(side * 0.13, 3.43, -0.6) * CFrame.Angles(0, 0, rad(side * 28)), ink)
	end
	part("Smile", V(0.16, 0.06, 0.06), at * C(0, 3.39, -0.62), ink)
	look.extras(at)
	Build.root = plaza
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
			-- Each screen turns the head and moves the arms. The hair and the hat go with the head.
			if p:GetAttribute("Limb") == nil and at:PointToObjectSpace(p.Position).Y > 3.05 then
				p:SetAttribute("Limb", "Head")
			end
		end
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "BotName"
	sign.Size = UDim2.fromOffset(120, 24)
	-- Where the names of players stand too.
	sign.SizeOffset = Vector2.new(0, 0.5)
	sign.StudsOffsetWorldSpace = V(0, 1.5, 0)
	sign.LightInfluence = 0
	sign.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Build.font
	label.Text = model.Name
	label:AddTag("HalfDrawLocalized")
	label.TextColor3 = Color3.fromHex("FFFFFF")
	label.TextSize = 19
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex(ink)
	edge.Thickness = 2
	edge.Parent = label
	label.Parent = sign
	sign.Parent = head
	head:SetAttribute("Bot", i)
	Build.tag(head, "HalfDrawQuizBot")
	model.WorldPivot = at
	model.Parent = plaza
	bots[i] = model
end

-- Puts each bot at a desk, or out of sight for zero. A desk with a bot seats nobody else.
function Quiz.arrange(places: { number })
	for i, seat in ipairs(seats) do
		seat.Disabled = table.find(places, i) ~= nil
	end
	for i, model in ipairs(bots) do
		local at = places[i] or 0
		model:PivotTo(if at > 0 then seats[at].CFrame * C(0, 0.1, 0) else C(Place.x, -60 - i * 8, Place.z))
	end
end

function Quiz.taken(i: number): boolean
	return seats[i].Occupant ~= nil
end

function Quiz.sit(i: number, human: Humanoid)
	seats[i]:Sit(human)
end

-- Paper flags on a sagging string between two points.
local function bunting(from: Vector3, to: Vector3, first: number)
	local count = 7
	local last = from
	for i = 1, count do
		local t = i / count
		local at = from:Lerp(to, t) - V(0, 4 * 2.6 * t * (1 - t), 0)
		Build.rod("QuizString", last, at, 0.16, "FFF4DA")
		local along = (at - last).Unit
		local middle = last:Lerp(at, 0.5)
		Build.triangle(
			"QuizFlag",
			middle - along * 1.15,
			middle + along * 1.15,
			middle - V(0, 2.7, 0),
			tints[(first + i) % #tints + 1],
			0.14
		)
		last = at
	end
end

local function surroundings(base: CFrame)
	local r = Place.radius
	for _, side in ipairs({ -1, 1 }) do
		-- Pencil posts with flags, from the way in to the board.
		local tips = {}
		for i, degree in ipairs({ 42, 78, 114 }) do
			local foot = rim(base, side * degree, r + 0.4) * C(0, -0.7, 0)
			Build.pencil(foot, tints[(i * 2 + side) % #tints + 1], 1.7, 15)
			tips[i] = foot.Position + V(0, 15, 0)
		end
		bunting(tips[1], tips[2], 1)
		bunting(tips[2], tips[3], 4)
		-- Seats for people who only watch.
		-- Clear of the desks and of where people land when they get up from one.
		for i, degree in ipairs({ 36, 95 }) do
			local seat = rim(base, side * degree, r - 6)
			local look = CFrame.lookAt(seat.Position, (base * C(0, 0, Place.board.z)).Position)
			Props.bench(look * CFrame.Angles(0, math.pi, 0), if i == 1 then "F28C6C" else "8FA8F0")
		end
		Props.lamp(rim(base, side * 31, r - 1), if side < 0 then coral else sky)
		-- A fence of crayons behind the board.
		for i = 0, 4 do
			local foot = rim(base, side * (138 + i * 9), r + 1.6)
			local tall = 7 + (i * 3 % 4) * 1.3
			Build.enlarge(foot, 1.9, function()
				Props.crayon(foot * C(0, tall / 3.8 - 0.5, 0), tints[(i + side) % #tints + 1], tall / 1.9)
			end)
		end
		Props.bush(rim(base, side * 128, r + 5) * C(0, -0.7, 0), 5, "6CC46A", if side < 0 then gold else pink)
	end
end

function Quiz.build()
	local base = C(Place.x, 0, Place.z) * CFrame.Angles(0, rad(Place.yaw), 0)
	ground(base)
	board(base)
	questions(base)
	for i in ipairs(Place.desks) do
		desk(base, i)
	end
	for i in ipairs(Quiz.names) do
		avatar(i)
	end
	Quiz.arrange({ 1, 2, 5 })
	surroundings(base)
end

return Quiz
