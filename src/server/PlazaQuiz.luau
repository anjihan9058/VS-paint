--!strict
-- The quiz plaza beside the lobby floor: a very big sheet of paper on a stage, drawing tables to guess at,
-- and flags and crayons around them. Everything tall stands at the rim, clear of the view of the sheet.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Place = require(Shared.QuizPlaza)
local Artist = require(Shared.BotArtist)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Quiz = {}
local seats: { Seat } = {}
local bots: { Model } = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local part, disc, ball = Build.part, Build.disc, Build.ball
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
	-- Turned a little towards the middle of the board.
	local turn = math.atan2(-spot.x * 0.55, spot.z - Place.board.z)
	here *= CFrame.Angles(0, -turn, 0)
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

-- A paint-pot robot with a brush on its head. They wait at the desks nobody uses.
local function robot(i: number)
	local model = Instance.new("Model")
	model.Name = Artist.names[i]
	local hex = ({ gold, pink, sky })[i]
	local base = C(0, 0, 0)
	local pieces = {
		part("Body", V(2, 1.9, 1.5), base * C(0, 1.2, 0), hex),
		part("Belt", V(2.1, 0.4, 1.6), base * C(0, 0.6, 0), "FFF4DA"),
		part("Head", V(2.5, 1.9, 2), base * C(0, 3.3, 0), "F6F8FF"),
		part("Cap", V(2.6, 0.4, 2.1), base * C(0, 4.35, 0), hex),
		part("Face", V(2, 1.2, 0.1), base * C(0, 3.3, -1.02), ink),
		ball("Eye", base * C(-0.45, 3.35, -1.06), 0.42, "8FF0D8", Enum.Material.Neon),
		ball("Eye", base * C(0.45, 3.35, -1.06), 0.42, "8FF0D8", Enum.Material.Neon),
		disc("Ear", base * C(-1.35, 3.3, 0) * CFrame.Angles(0, 0, rad(90)), 0.9, 0.3, hex),
		disc("Ear", base * C(1.35, 3.3, 0) * CFrame.Angles(0, 0, rad(90)), 0.9, 0.3, hex),
		disc("Handle", base * C(0, 5.1, 0), 0.3, 1.2, "C98B52"),
		ball("Tuft", base * C(0, 5.9, 0), 0.75, hex),
		part("Arm", V(0.55, 0.55, 2), base * C(-1.2, 1.6, -0.9) * CFrame.Angles(rad(12), 0, 0), "F6F8FF"),
		part("Arm", V(0.55, 0.55, 2), base * C(1.2, 1.6, -0.9) * CFrame.Angles(rad(12), 0, 0), "F6F8FF"),
	}
	for _, p in ipairs(pieces) do
		p.Parent = model
	end
	pieces[3]:SetAttribute("Bot", i)
	Build.tag(pieces[3], "HalfDrawQuizBot")
	model.WorldPivot = base
	model.Parent = Build.root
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
	for i in ipairs(Artist.names) do
		robot(i)
	end
	Quiz.arrange({ 1, 2, 5 })
	surroundings(base)
end

return Quiz
