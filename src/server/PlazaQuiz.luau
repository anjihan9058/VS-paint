--!strict
-- A small round plaza beside the lobby floor: one big sheet of paper and four answer pads in front of it.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Place = require(Shared.QuizPlaza)
local Build = require(script.Parent.Build)
local Quiz = {}
local V = Vector3.new
local C = CFrame.new
local rad = math.rad
local part, disc = Build.part, Build.disc
local ink, paper, gold, coral, sky, lilac = "34304F", "FFF4DA", "FFC845", "FF7A59", "5AA9F7", "B48CF2"

local function ground(base: CFrame)
	disc("QuizFloor", base * C(0, -1, 0), Place.radius * 2, 2, "86CAF8", true)
	disc("QuizFloorMiddle", base * C(0, -0.96, 0), Place.radius * 2 - 7, 2, "FFE7BE", true)
	-- A short way over the lawn from the lobby floor.
	part("QuizWay", V(15, 1.4, 9), base * C(0, -0.74, Place.radius + 1.5), "86CAF8", true)
	-- The same low rounded step as around the lobby, open towards it.
	Build.ring("QuizKerb", base * C(0, -0.6, 0), Place.radius - 0.6, 2.4, 1.3, 40, { "FF8558" }, true, nil, function(d)
		return d > 30 and d < 180
	end)
	Build.ring("QuizKerb", base * C(0, -0.6, 0), Place.radius - 0.6, 2.4, 1.3, 40, { "4FA5F7" }, true, nil, function(d)
		return d >= 180 and d < 330
	end)
end

local function board(base: CFrame)
	local b = Place.board
	local face = base * C(0, b.y, b.z)
	part("QuizFrame", V(b.w + 3, b.h + 3, 1), face * C(0, 0, -0.9), ink, true)
	part("QuizFrame", V(b.w + 2, b.h + 2, 1), face * C(0, 0, -0.65), gold, true)
	local sheet = part("QuizSheet", V(b.w, b.h, 0.3), face, paper)
	Build.tag(sheet, "HalfDrawQuizBoard")
	for _, side in ipairs({ -1, 1 }) do
		local foot = base * C(side * (b.w / 2 + 2.6), -0.7, b.z - 0.6)
		Build.pencil(foot, if side < 0 then coral else sky, 2.2, b.y + b.h / 2 + 2.7)
	end
	local sign = face * C(0, b.h / 2 + 3.6, -0.4)
	part("QuizSignEdge", V(21, 5.4, 1.2), sign, ink)
	local name = part("QuizSign", V(20, 4.4, 0.3), sign * C(0, 0, 0.62), lilac)
	Build.label(name, Build.back, "퀴즈 광장", "FFFFFF", 0.08)
	-- Clients hang a label here that can be read from the arrival mat.
	local anchor = Build.hidden("QuizStart", V(1, 1, 1), face * C(0, b.h / 2 + 8, 0))
	anchor:SetAttribute("Sign", "다 같이 퀴즈!")
	Build.tag(anchor, "HalfDrawStart")
end

local function pads(base: CFrame)
	for i, spot in ipairs(Place.pads) do
		local middle = base * C(spot.x, 0, spot.z)
		disc("QuizPadEdge", middle * C(0, -0.32, 0), Place.reach * 2 + 1, 1, ink, true)
		local top = disc("QuizPad", middle * C(0, -0.26, 0), Place.reach * 2, 1, Place.colors[i], true)
		top:SetAttribute("Choice", i)
		Build.tag(top, "HalfDrawQuizPad")
		-- A flat letter, readable for somebody who faces the board.
		local flat = middle * C(0, 0.27, 0) * CFrame.Angles(rad(-90), 0, 0)
		local card = part("QuizLetter", V(5, 5, 0.06), flat, Place.colors[i])
		card.CastShadow = false
		Build.label(card, Build.back, string.char(64 + i), "FFFFFF", 0.02)
		local spark = Build.spray(Build.hidden("QuizSpark", V(8, 0.2, 8), middle * C(0, 0.5, 0)), {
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

function Quiz.build()
	local base = C(Place.x, 0, Place.z) * CFrame.Angles(0, rad(Place.yaw), 0)
	ground(base)
	board(base)
	pads(base)
end

return Quiz
