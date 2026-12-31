--!strict
-- The quiz plaza beside the lobby floor: a big sheet of paper on a stage, four puddles of paint to answer in,
-- and seats, flags and crayons around them. Everything tall stands at the rim, clear of the view of the sheet.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Place = require(Shared.QuizPlaza)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.PlazaProps)
local Quiz = {}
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
		local spot = rim(base, 180 - side * 53, Place.radius - 5.5)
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

local function pads(base: CFrame)
	for i, spot in ipairs(Place.pads) do
		local middle = base * C(spot.x, 0, spot.z)
		-- Each pad is a puddle of its own paint.
		Props.blot(middle * CFrame.Angles(0, i * 1.3, 0), Place.colors[i], Place.reach * 1.75)
		disc("QuizPadEdge", middle * C(0, -0.22, 0), Place.reach * 2 + 1, 1, ink, true)
		local top = disc("QuizPad", middle * C(0, -0.16, 0), Place.reach * 2, 1, Place.colors[i], true)
		top:SetAttribute("Choice", i)
		Build.tag(top, "HalfDrawQuizPad")
		-- A flat letter, readable for somebody who faces the board.
		local flat = middle * C(0, 0.37, 0) * CFrame.Angles(rad(-90), 0, 0)
		local card = part("QuizLetter", V(6, 6, 0.06), flat, Place.colors[i])
		card.CastShadow = false
		Build.label(card, Build.back, string.char(64 + i), "FFFFFF", 0.02)
		local spark = Build.spray(Build.hidden("QuizSpark", V(9, 0.2, 9), middle * C(0, 0.6, 0)), {
			color = { "FFFFFF", Place.colors[i] },
			rate = 0,
			life = { 0.8, 1.4 },
			speed = { 10, 17 },
			size = { 0.9, 0.2 },
			pull = -16,
			spread = 22,
			glow = 0.4,
		})
		spark.Name = "Spark"
		spark.Parent = top
	end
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
		for i, degree in ipairs({ 57, 95 }) do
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
	pads(base)
	surroundings(base)
end

return Quiz
