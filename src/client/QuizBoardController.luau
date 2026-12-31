--!strict
-- The shared quiz as one player sees it: the big sheet, the answer over each pad, and a strip at the bottom.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(Shared.Topics)
local Config = require(Shared.Config)
local Place = require(Shared.QuizPlaza)
local Renderer = require(script.Parent.CanvasRenderer)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)
local Board = {}
local Q = Config.Quiz
local density = 30
local names = { people = "플레이어 작품", mixed = "플레이어 + 봇", bot = "봇 작품" }
local grey = Color3.fromHex("C9C6D3")

type Pad = { part: BasePart, color: Color3, choice: number, gui: BillboardGui, text: TextLabel }
local root: Frame? = nil
local pads: { [Instance]: Pad } = {}
local clocks: { (number) -> () } = {}

local function feet(): Vector3?
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	return if body and body:IsA("BasePart") then body.Position else nil
end

local function onFloor(): boolean
	local spot = feet()
	return spot ~= nil and Place.inside(spot.X, spot.Z)
end

local function padHere(): number
	local spot = feet()
	return if spot then Place.pad(spot.X, spot.Z) else 0
end

local function letter(i: number): string
	return string.char(64 + i)
end

local function draw(app: any)
	local sheet = root
	if not sheet then
		return
	end
	table.clear(clocks)
	sheet:ClearAllChildren()
	local w, h = sheet.Size.X.Offset, sheet.Size.Y.Offset
	local q = app.quizBoard
	if not q or q.phase == "idle" or q.phase == "pulled" then
		local pulled = q and q.phase == "pulled"
		UI.mark(sheet, "quiz", w / 2 - 95, h * 0.13, 190, UI.lilac)
		UI.text(
			sheet,
			if pulled then "다음 그림을 준비하고 있어요" else "이 그림의 주제는 뭘까요?",
			20,
			h * 0.52,
			w - 40,
			80,
			64
		)
		UI.text(
			sheet,
			if pulled
				then "신고된 그림은 가리고 다시 확인해요."
				else "퀴즈 광장에 들어오면 바로 시작해요. 정답 발판에 서세요!",
			20,
			h * 0.68,
			w - 40,
			56,
			36,
			UI.muted
		)
		return
	end
	local result = q.phase == "result"
	-- Header: what this is, and how long is left.
	UI.box(sheet, 0, 0, w, 66, UI.ink)
	local title = if result then "정답은  " .. Topics[q.choices[q.answer]] else "이 그림의 주제는?"
	UI.text(sheet, title, 26, 4, w - 330, 58, 46, if result then UI.gold else UI.white, true)
	UI.text(sheet, names[q.source] or "", w - 300, 4, 178, 58, 26, UI.lilac)
	local time = UI.text(sheet, "", w - 118, 4, 100, 58, 46, UI.gold)
	local bar = UI.box(sheet, 0, 66, w, 10, UI.mint)
	table.insert(clocks, function(left: number)
		time.Text = tostring(math.ceil(left))
		bar.Size =
			UDim2.fromOffset(w * math.clamp(left / (if result then Config.QuizPlaza.Result else Q.Seconds), 0, 1), 10)
		bar.BackgroundColor3 = if left <= 4 and not result then UI.coral else UI.mint
	end)
	-- Two halves make a wide picture and four quarters a square one.
	local room = h - 76 - 102
	local old = q.pixels and buffer.len(q.pixels) == 16384
	local wide = q.mode == 2 and not old
	local pw = if wide then math.min(w - 40, (room - 16) * 2) else room - 16
	local ph = if wide then pw / 2 else pw
	local frame = UI.box(sheet, (w - pw) / 2 - 5, 76 + (room - ph) / 2 - 5, pw + 10, ph + 10, UI.ink, 6)
	local canvas = UI.box(frame, 5, 5, pw, ph, UI.white)
	if q.pixels then
		local image =
			Renderer.new(canvas, if old then 128 else 256, if old or wide then 128 else 256, app.settings.fallback)
		image.write(q.pixels)
	else
		UI.text(canvas, "볼 수 없는 그림이에요", 10, ph / 2 - 40, pw - 20, 80, 44, UI.muted)
	end
	local gap = 14
	local cw = (w - gap * 5) / 4
	for i, topic in ipairs(q.choices) do
		local right = result and i == q.answer
		local color = if result and not right then grey else Color3.fromHex(Place.colors[i])
		local chip = UI.box(sheet, gap + (i - 1) * (cw + gap), h - 92, cw, 78, color, 16)
		UI.outline(chip, if right then 7 else 3)
		UI.text(UI.box(chip, 10, 12, 54, 54, UI.ink, 14), letter(i), 0, 0, 54, 54, 38, UI.white)
		local text = UI.text(chip, Topics[topic], 70, 2, cw - 78, 74, 34)
		text.TextWrapped = true
		UI.fit(text, 34)
	end
end

local function label(app: any)
	local q = app.quizBoard
	local live = q ~= nil and (q.phase == "question" or q.phase == "result")
	for _, pad in pairs(pads) do
		local right = live and q.phase == "result" and q.answer == pad.choice
		local dim = live and q.phase == "result" and not right
		pad.part.Color = if dim then grey else pad.color
		if live then
			pad.text.Text = Topics[q.choices[pad.choice]]
			UI.fit(pad.text, 15)
		end
		if right and not app.settings.reduce then
			local spark = pad.part:FindFirstChild("Spark")
			if spark and spark:IsA("ParticleEmitter") then
				spark:Emit(46)
			end
		end
	end
end

function Board.receive(app: any, packet: any)
	local before = app.quizBoard
	if not packet.pixels and not packet.hidden and before and before.token == packet.token then
		packet.pixels = before.pixels
	end
	app.quizBoard = packet
	draw(app)
	label(app)
	if app.state.state == "Lobby" and app.page == "lobby" and onFloor() then
		if packet.phase == "question" then
			Sound.play("slide")
		elseif packet.phase == "result" and packet.picked > 0 and not packet.mine then
			Sound.play(if packet.picked == packet.answer then "win" else "hurry")
		end
	end
end

local function send(app: any, action: string, q: any)
	app.send("QuizPlaza", action, q.token)
end

-- Two short lines and the buttons that fit the moment. Returns whether it is showing.
function Board.strip(app: any, r: any): () -> boolean
	local holder = UI.box(app.root, 0, 0, app.w, app.h, nil)
	holder.Name = "QuizStrip"
	holder.Visible = false
	local seen: any = nil
	local wasLiked = false
	local badge: Frame, mark: TextLabel, status: TextLabel, tip: TextLabel
	local function build(q: any)
		holder:ClearAllChildren()
		local card = UI.card(holder, r.x, r.y, r.w, r.h, UI.paper, 16)
		local real = q ~= nil and q.source ~= "bot" and not q.mine and not q.hidden and q.pixels ~= nil
		local report = real and (q.phase == "question" or q.phase == "result")
		local like = real and q.phase == "result"
		local right = r.w - 4
		if report then
			right -= 60
			UI.button(card, "신고", right, 4, 60, 44, UI.white, function()
				app.confirm("이 그림을 숨기고 다시 심사를 요청할까요?", function()
					if app.quizBoard and app.quizBoard.token == q.token then
						send(app, "report", q)
					end
				end)
			end)
			right -= 5
		end
		if like then
			right -= 72
			UI.button(
				card,
				if q.liked then "완료" else "추천",
				right,
				4,
				72,
				44,
				if q.liked then UI.mint else UI.gold,
				function()
					if not q.liked then
						q.liked = true
						send(app, "like", q)
					end
				end,
				"thumb"
			)
			right -= 5
		end
		badge = UI.box(card, 7, 7, 38, 38, UI.faint, 12)
		mark = UI.text(badge, "", 0, 0, 38, 38, 24, UI.ink)
		status = UI.text(card, "", 53, 5, right - 57, 23, 16, nil, true)
		tip = UI.text(card, "", 53, 28, right - 57, 18, 13, UI.ink2, true)
	end
	local lastCount = -1
	return function(): boolean
		local show = onFloor()
		holder.Visible = show
		if not show then
			return false
		end
		local q = app.quizBoard
		local liked = q ~= nil and q.liked == true
		if seen == nil or seen ~= (q or false) or liked ~= wasLiked then
			seen, wasLiked = q or false, liked
			build(q)
		end
		local pad = padHere()
		if not q or q.phase == "idle" or q.phase == "pulled" then
			mark.Text, badge.BackgroundColor3 = "?", UI.lilac
			status.Text = "그림을 고르고 있어요"
			tip.Text = "곧 큰 종이에 그림이 나와요."
			return true
		end
		local left = math.max(0, math.ceil(q.deadline - workspace:GetServerTimeNow()))
		if q.phase == "result" then
			pad = q.picked
		end
		mark.Text = if pad > 0 then letter(pad) else "?"
		badge.BackgroundColor3 = if pad > 0 then Color3.fromHex(Place.colors[pad]) else UI.faint
		if q.phase == "question" then
			if q.mine then
				status.Text = "내가 그린 그림이에요!"
				tip.Text = left .. "초  ·  모두 맞힐 수 있을까요?"
			elseif q.hidden then
				status.Text = "이 그림은 볼 수 없어요"
				tip.Text = left .. "초 뒤 다음으로 넘어가요."
			else
				status.Text = if pad > 0 then Topics[q.choices[pad]] else "정답 발판에 서세요"
				tip.Text = left
					.. "초  ·  "
					.. (
						if q.today >= Q.Daily
							then "오늘 코인 완료, 연습 중"
							else "정답 +" .. Q.Coins .. "코인"
					)
				if left ~= lastCount and left <= 3 and left > 0 then
					Sound.play("count")
				end
			end
		else
			local score = q.players .. "명 중 " .. q.right .. "명 정답"
			status.Text = if q.mine
				then (if q.players > 0 then score else "아무도 고르지 않았어요")
				elseif q.picked == 0 then "발판에 서야 답이 돼요"
				elseif q.picked == q.answer then (if q.paid > 0
					then "정답!  +" .. q.paid .. "코인"
					else "정답!")
				else "아쉬워요!"
			tip.Text = if q.mine then "내가 그린 그림이에요!" else score
		end
		lastCount = left
		return true
	end
end

function Board.start(app: any, parent: Instance)
	local function addBoard(sheet: Instance)
		if root or not sheet:IsA("BasePart") then
			return
		end
		local surface = Instance.new("SurfaceGui")
		surface.Name = "QuizBoard"
		surface.Adornee = sheet
		surface.Face = Enum.NormalId.Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = density
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.ResetOnSpawn = false
		surface.MaxDistance = 220
		surface.Parent = parent
		root = UI.box(surface, 0, 0, sheet.Size.X * density, sheet.Size.Y * density, UI.paper)
		draw(app)
	end
	local function addPad(part: Instance)
		local choice = part:GetAttribute("Choice")
		if pads[part] or not part:IsA("BasePart") or type(choice) ~= "number" then
			return
		end
		-- Sized in pixels, so the answers stay readable on a phone.
		local gui = Instance.new("BillboardGui")
		gui.Name = "QuizAnswer"
		gui.Adornee = part
		gui.Size = UDim2.fromOffset(104, 42)
		-- On the near edge of the pad, so it does not cover whoever stands there.
		local turn = math.rad(Place.yaw)
		gui.StudsOffsetWorldSpace = Vector3.new(math.sin(turn) * Place.reach, 0.8, math.cos(turn) * Place.reach)
		gui.AlwaysOnTop = true
		gui.ResetOnSpawn = false
		gui.Enabled = false
		gui.Parent = parent
		local pill = UI.box(gui, 2, 2, 100, 38, UI.white, 12)
		UI.outline(pill, 2.5)
		local color = Color3.fromHex(Place.colors[choice])
		UI.text(UI.box(pill, 4, 6, 24, 26, color, 8), letter(choice), 0, 0, 24, 26, 17)
		local text = UI.text(pill, "", 30, 1, 67, 36, 15)
		text.TextWrapped = true
		pads[part] = { part = part, color = color, choice = choice, gui = gui, text = text }
		label(app)
	end
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizBoard"):Connect(addBoard)
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizPad"):Connect(addPad)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawQuizBoard")) do
		addBoard(sheet)
	end
	for _, part in ipairs(CollectionService:GetTagged("HalfDrawQuizPad")) do
		addPad(part)
	end
	RunService.Heartbeat:Connect(function()
		local q = app.quizBoard
		local live = q ~= nil and (q.phase == "question" or q.phase == "result")
		local idle = app.state.state == "Lobby" and app.page == "lobby"
		local spot = feet()
		local close = spot ~= nil and Place.distance(spot.X, spot.Z) < Place.radius + 12
		for _, pad in pairs(pads) do
			pad.gui.Enabled = live and idle and close
		end
		if live then
			local left = math.max(0, q.deadline - workspace:GetServerTimeNow())
			for _, tick in ipairs(clocks) do
				tick(left)
			end
		end
	end)
end

return Board
