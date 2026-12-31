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
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)
local Board = {}
local Q = Config.Quiz
-- Pixels per stud: the sheet is always laid out 900 pixels wide.
local density = 900 / Place.board.w
local names = { people = "플레이어 작품", mixed = "플레이어 + 봇", bot = "봇 작품" }
local grey = Color3.fromHex("C9C6D3")

type Pad = { part: BasePart, color: Color3, choice: number, gui: BillboardGui, text: TextLabel, pill: Frame }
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

-- Whole-sentence themes need more room than nouns everywhere they are written.
local function long(q: any): boolean
	for _, topic in ipairs(q.choices) do
		if (utf8.len(Topics[topic]) or 0) > 14 then
			return true
		end
	end
	return false
end

-- The picture at its true proportions, as large as the room allows.
local function paint(app: any, parent: Instance, q: any, x: number, y: number, w: number, h: number)
	local old = q.pixels and buffer.len(q.pixels) == 16384
	local wide = q.mode == 2 and not old
	local pw = if wide then math.min(w, h * 2) else math.min(w, h)
	local ph = if wide then pw / 2 else pw
	local frame = UI.box(parent, x + (w - pw) / 2 - 5, y + (h - ph) / 2 - 5, pw + 10, ph + 10, UI.ink, 6)
	local canvas = UI.box(frame, 5, 5, pw, ph, UI.white)
	if q.pixels then
		local image =
			Renderer.new(canvas, if old then 128 else 256, if old or wide then 128 else 256, app.settings.fallback)
		image.write(q.pixels)
		-- Where one drawer's part ends. Only over the preview, as in the private quiz.
		if not old then
			local dash = math.max(5, math.floor(pw / 60))
			for i = 0, ph - dash, dash * 2 do
				UI.box(canvas, pw / 2, i, 1, dash, UI.ink).BackgroundTransparency = 0.49
			end
			if q.mode == 4 then
				for i = 0, pw - dash, dash * 2 do
					UI.box(canvas, i, ph / 2, dash, 1, UI.ink).BackgroundTransparency = 0.49
				end
			end
		end
	else
		UI.text(canvas, "볼 수 없는 그림이에요", 10, ph / 2 - 40, pw - 20, 80, 44, UI.muted)
	end
end

-- True while all of the big sheet is on screen.
local function sheetInView(): boolean
	local camera = workspace.CurrentCamera
	if not camera then
		return true
	end
	local b = Place.board
	for _, side in ipairs({ -1, 1 }) do
		local x, z = Place.out(side * b.w * 0.42, b.z)
		local _, seen = camera:WorldToViewportPoint(Vector3.new(x, b.y, z))
		if not seen then
			return false
		end
	end
	return true
end

local function guests(): number
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		local body = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and Place.inside(body.Position.X, body.Position.Z) then
			n += 1
		end
	end
	return n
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
	local wordy = long(q)
	local title = if result then "정답은  " .. Topics[q.choices[q.answer]] else "이 그림의 주제는?"
	local head = UI.text(sheet, title, 26, 4, w - 330, 58, 46, if result then UI.gold else UI.white, true)
	if result and wordy then
		head.TextWrapped = true
		UI.fit(head, 25)
	end
	UI.text(sheet, names[q.source] or "", w - 300, 4, 178, 58, 26, UI.lilac)
	local time = UI.text(sheet, "", w - 118, 4, 100, 58, 46, UI.gold)
	local bar = UI.box(sheet, 0, 66, w, 10, UI.mint)
	table.insert(clocks, function(left: number)
		time.Text = tostring(math.ceil(left))
		bar.Size = UDim2.fromOffset(w * math.clamp(left / q.duration, 0, 1), 10)
		bar.BackgroundColor3 = if left <= 4 and not result then UI.coral else UI.mint
	end)
	-- Two halves make a wide picture and four quarters a square one.
	-- Four answers in a row, or two by two when they are sentences.
	local columns = if wordy then 2 else 4
	local gap = if wordy then 10 else 14
	local ch = if wordy then 80 else 78
	local cw = (w - gap * (columns + 1)) / columns
	local foot = (ch + gap) * 4 / columns
	paint(app, sheet, q, 20, 76 + 8, w - 40, h - 76 - foot - 26)
	for i, topic in ipairs(q.choices) do
		local right = result and i == q.answer
		local color = if result and not right then grey else Color3.fromHex(Place.colors[i])
		local column, row = (i - 1) % columns, math.floor((i - 1) / columns)
		local chip = UI.box(sheet, gap + column * (cw + gap), h - foot + row * (ch + gap), cw, ch, color, 16)
		UI.outline(chip, if right then 7 else 3)
		UI.text(UI.box(chip, 10, (ch - 54) / 2, 54, 54, UI.ink, 14), letter(i), 0, 0, 54, 54, 38, UI.white)
		local text = UI.text(chip, Topics[topic], 70, 2, cw - 78, ch - 4, 34)
		text.TextWrapped = true
		-- Small enough for two lines when one would not do.
		UI.fit(text, if (utf8.len(Topics[topic]) or 0) > 5 then 29 else 34)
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
			-- A sentence does not fit over a pad. The letter does, and the sentence is on the sheet and the strip.
			local wordy = long(q)
			pad.text.Visible = not wordy
			pad.pill.Size = UDim2.fromOffset(if wordy then 32 else 100, 38)
			pad.pill.Position = UDim2.fromOffset(if wordy then 36 else 2, 2)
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
	-- Everybody chose early: the same question with less time left.
	local sooner = before ~= nil and before.token == packet.token and before.phase == packet.phase
	app.quizBoard = packet
	if sooner then
		return
	end
	if packet.phase == "result" and not packet.mine and not packet.hidden then
		app.quizStreak = if packet.picked == packet.answer then (app.quizStreak or 0) + 1 else 0
	end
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
function Board.strip(app: any, layout: any, down: number): () -> boolean
	local r = layout.queue
	local holder = UI.box(app.root, 0, 0, app.w, app.h, nil)
	holder.Name = "QuizStrip"
	holder.Visible = false
	local go = layout.together
	local visit = UI.button(app.root, "", go.x, go.y + down, go.w, go.h, UI.lilac, function()
		app.send("QuizPlaza", "visit")
	end)
	visit.Name = "다 같이 퀴즈"
	local caption = UI.text(visit, "다 같이 퀴즈", 6, 3, go.w - 12, 20, 16)
	local people = UI.text(visit, "", 6, 21, go.w - 12, 16, 12, UI.ink2)
	caption.Name = "Title"
	local peek: Frame? = nil
	local checked, counted = 0, -1
	local seen: any = nil
	local wasLiked = false
	local badge: Frame, mark: TextLabel, status: TextLabel, tip: TextLabel
	local function build(q: any)
		holder:ClearAllChildren()
		peek = nil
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
		if q ~= nil and q.pixels then
			local p = layout.peek
			local box = UI.box(holder, 0, 0, app.w, app.h, nil)
			box.Name = "QuizPeek"
			box.Visible = not sheetInView()
			paint(app, box, q, p.x, p.y + down, p.w, p.h)
			local wordy = long(q)
			for i, c in ipairs(if wordy then p.sentences else p.choices) do
				local best = q.phase == "result" and i == q.answer
				local color = if q.phase == "result" and not best then grey else Color3.fromHex(Place.colors[i])
				local chip = UI.box(box, c.x, c.y + down, c.w, c.h, color, 8)
				UI.outline(chip, if best then 3.5 else 2)
				UI.text(chip, letter(i), 4, 0, 16, c.h, 14)
				local text = UI.text(chip, Topics[q.choices[i]], 21, 0, c.w - 24, c.h, 13)
				text.TextWrapped = true
				UI.fit(text, if wordy then 12 else 13)
			end
			peek = box
		end
		if q ~= nil and q.phase == "result" and q.picked == q.answer and not q.mine and not q.cheered then
			q.cheered = true
			if not app.settings.reduce then
				Effects.confetti(holder, r.x + r.w / 2, r.y, 190)
			end
		end
		badge = UI.box(card, 7, 7, 38, 38, UI.faint, 12)
		mark = UI.text(badge, "", 0, 0, 38, 38, 24, UI.ink)
		status = UI.text(card, "", 53, 5, right - 57, 23, 16, nil, true)
		tip = UI.text(card, "", 53, 28, right - 57, 18, 13, UI.ink2, true)
	end
	-- What the player stands on. A sentence takes two smaller lines.
	local function say(value: string)
		local wordy = (utf8.len(value) or 0) > 14
		status.TextWrapped = wordy
		status.Position = UDim2.fromOffset(53, if wordy then 2 else 5)
		status.Size = UDim2.fromOffset(status.Size.X.Offset, if wordy then 32 else 23)
		tip.Position = UDim2.fromOffset(53, if wordy then 34 else 28)
		tip.Size = UDim2.fromOffset(tip.Size.X.Offset, if wordy then 15 else 18)
		status.Text = value
		UI.fit(status, if wordy then 13 else 16)
	end
	local lastCount = -1
	return function(): boolean
		local show = onFloor()
		holder.Visible = show
		local spot = feet()
		visit.Visible = not show and spot ~= nil and Place.distance(spot.X, spot.Z) > Place.radius + 14
		if os.clock() - checked > 0.3 then
			checked = os.clock()
			if visit.Visible then
				local n = guests()
				if n ~= counted then
					counted = n
					people.Text = if n > 0 then n .. "명이 풀고 있어요" else "눌러서 바로 가기"
				end
			elseif peek then
				peek.Visible = not sheetInView()
			end
		end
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
				say(if pad > 0 then Topics[q.choices[pad]] else "정답 발판에 서세요")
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
				elseif q.picked == q.answer then (if (app.quizStreak or 0) > 1
					then app.quizStreak .. "연속 정답!"
					else "정답!") .. (if q.paid > 0 then "  +" .. q.paid .. "코인" else "")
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
		pads[part] = { part = part, color = color, choice = choice, gui = gui, text = text, pill = pill }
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
