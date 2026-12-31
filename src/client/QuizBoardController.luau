--!strict
-- The shared quiz as one player sees it: the big sheet, how close everybody is, and the answer field.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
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

local medals = { UI.gold, Color3.fromHex("D7DCEA"), Color3.fromHex("F0A873") }

type Bubble = { gui: BillboardGui, pill: Frame, text: TextLabel, shown: string }
local root: Frame? = nil
local bots: { [number]: BasePart } = {}
local bubbles: { [number]: Bubble } = {}
-- What changes while one picture is up: the clock, the clue and the scores.
local clocks: { (number) -> () } = {}
local folder: Instance? = nil
local beam: BasePart? = nil
local filming = false

local function feet(): Vector3?
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	return if body and body:IsA("BasePart") then body.Position else nil
end

local function onFloor(): boolean
	local spot = feet()
	return spot ~= nil and Place.inside(spot.X, spot.Z)
end

-- Cold blue, then warmer and warmer.
local function heat(near: number): Color3
	return if near >= 100
		then UI.mint
		elseif near >= 75 then UI.coral
		elseif near >= 45 then UI.gold
		else Color3.fromHex("BFE2FF")
end

local function standing(line: any): string
	return if line.place then line.place .. "등" elseif line.near then line.near .. "%" else "…"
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
			if pulled then "다음 그림을 준비하고 있어요" else "이 그림의 제목은 뭘까요?",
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
				else "의자에 앉으면 시작해요. 제목을 가장 먼저 맞히면 1등!",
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
	-- Header: how long is left on the side that menus never cover, then what this is.
	UI.box(sheet, 0, 0, w, 60, UI.ink)
	local time = UI.text(sheet, "", 14, 2, 84, 56, 46, UI.gold)
	local title = if result then "정답은  " .. Topics[q.answer] else "이 그림의 제목은?"
	local head = UI.text(sheet, title, 104, 2, w - 330, 56, 42, if result then UI.gold else UI.white, true)
	if result and (utf8.len(Topics[q.answer]) or 0) > 14 then
		head.TextWrapped = true
		UI.fit(head, 24)
	end
	UI.text(sheet, names[q.source] or "", w - 216, 2, 200, 56, 26, UI.lilac)
	local bar = UI.box(sheet, 0, 60, w, 8, UI.mint)
	table.insert(clocks, function(left: number)
		time.Text = tostring(math.ceil(left))
		bar.Size = UDim2.fromOffset(w * math.clamp(left / q.duration, 0, 1), 8)
		bar.BackgroundColor3 = if left <= 5 and not result then UI.coral else UI.mint
	end)
	if not result then
		-- The drawing fills the sheet, with the first letters of the title under it.
		local foot = 58
		paint(app, sheet, q, 14, 76, w - 28, h - 76 - foot - 8)
		local strip = UI.box(sheet, 14, h - foot, w - 28, foot - 8, UI.warm, 14)
		local clue = UI.text(strip, "", 14, 0, w - 170, foot - 8, 36)
		UI.text(strip, q.length .. "글자", w - 150, 0, 108, foot - 8, 26, UI.ink2)
		local shown = ""
		table.insert(clocks, function()
			if shown ~= q.hint then
				shown = q.hint
				clue.Text = shown
				UI.fit(clue, 36)
				strip.BackgroundColor3 = if q.stage == 2 then UI.mint elseif q.stage == 1 then UI.gold else UI.warm
			end
		end)
		return
	end
	-- The drawing beside the ranking.
	local side = 316
	paint(app, sheet, q, 14, 78, w - side - 42, h - 92)
	local x, row = w - side - 12, math.floor((h - 84) / 7)
	UI.text(sheet, "이번 문제 순위", x, 74, side, row - 8, 30, UI.ink2)
	for i, line in ipairs(q.scores) do
		if i > 6 then
			break
		end
		local mine = line.id == Players.LocalPlayer.UserId
		local slot = UI.box(sheet, x, 74 + i * row, side, row - 10, if mine then UI.gold else UI.white, 14)
		UI.outline(slot, if mine then 4 else 2)
		local tall = row - 10
		local tint = if line.place then medals[line.place] or UI.mint else UI.faint
		UI.text(
			UI.box(slot, 8, 8, 50, tall - 16, tint, 12),
			if line.place then tostring(line.place) else "-",
			0,
			0,
			50,
			tall - 16,
			30
		)
		UI.text(slot, if mine then "나" else line.name, 66, 0, side - 178, tall, 28, nil, true)
		UI.text(
			slot,
			if line.place then "정답!" elseif line.near then line.near .. "%" else "-",
			side - 108,
			0,
			98,
			tall,
			28,
			if line.place then Color3.fromHex("007A63") else UI.ink2
		)
	end
	if #q.scores == 0 then
		UI.text(sheet, "아무도 답하지 않았어요", x, 74 + row, side, row, 26, UI.muted)
	end
end

-- Where somebody's score floats: over a bot's head or a player's.
local function head(id: number): BasePart?
	if id < 0 then
		return bots[-id]
	end
	local p = Players:GetPlayerByUserId(id)
	local top = p and p.Character and p.Character:FindFirstChild("Head")
	return if top and top:IsA("BasePart") then top else nil
end

-- How close everybody is, live. Percentages only: typed text stays with whoever typed it.
local function float(app: any, live: boolean)
	local q = app.quizBoard
	local keep: { [number]: boolean } = {}
	local parent = folder
	if live and parent then
		for _, line in ipairs(q.scores or {}) do
			local part = head(line.id)
			if not part then
				continue
			end
			keep[line.id] = true
			local b = bubbles[line.id]
			if not b then
				local gui = Instance.new("BillboardGui")
				gui.Name = "QuizScore"
				gui.Size = UDim2.fromOffset(66, 34)
				gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
				gui.AlwaysOnTop = true
				gui.ResetOnSpawn = false
				gui.MaxDistance = 130
				gui.Parent = parent
				local pill = UI.box(gui, 3, 3, 60, 28, UI.white, 14)
				UI.outline(pill, 2.5)
				b = { gui = gui, pill = pill, text = UI.text(pill, "", 2, 0, 56, 28, 17), shown = "" }
				bubbles[line.id] = b
			end
			b.gui.Adornee = part
			local value = standing(line)
			if b.shown ~= value then
				b.shown = value
				b.text.Text = value
				b.pill.BackgroundColor3 = if line.place
					then medals[line.place] or UI.mint
					elseif line.near then heat(line.near)
					else UI.white
				if not app.settings.reduce then
					Effects.pop(b.pill, 0.7)
				end
			end
		end
	end
	for id, b in pairs(bubbles) do
		if not keep[id] then
			b.gui:Destroy()
			bubbles[id] = nil
		end
	end
end

-- A column of light on whoever was first.
local function crown(app: any)
	if beam then
		beam:Destroy()
		beam = nil
	end
	local q = app.quizBoard
	local best = q and q.phase == "result" and q.scores[1]
	local part = best and best.place == 1 and head(best.id)
	if not part then
		return
	end
	local light = Instance.new("Part")
	light.Name = "QuizWinner"
	light.Shape = Enum.PartType.Cylinder
	light.Size = Vector3.new(34, 7, 7)
	light.CFrame = CFrame.new(part.Position + Vector3.new(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	light.Color = UI.gold
	light.Material = Enum.Material.Neon
	light.Transparency = 0.72
	light.Anchored = true
	light.CanCollide = false
	light.CanQuery = false
	light.CanTouch = false
	light.CastShadow = false
	light.Parent = workspace
	beam = light
end

function Board.receive(app: any, packet: any)
	local before = app.quizBoard
	local same = before ~= nil and before.token == packet.token
	if packet.phase == "update" or packet.phase == "guess" then
		-- Small changes go into the question on screen, so nobody loses the text they are typing.
		if not same then
			return
		end
		if packet.phase == "update" then
			before.hint, before.stage = packet.hint, packet.stage
			before.deadline, before.scores = packet.deadline, packet.scores
			return
		end
		before.near, before.place, before.last = packet.best, packet.place, packet.near
		before.tries = (before.tries or 0) + 1
		Sound.play(if packet.place then "win" else "pop")
		return
	end
	if not packet.pixels and not packet.hidden and same then
		packet.pixels = before.pixels
	end
	app.quizBoard = packet
	if packet.phase == "result" and not packet.mine and not packet.hidden then
		app.quizStreak = if packet.place == 1 then (app.quizStreak or 0) + 1 else 0
	end
	draw(app)
	crown(app)
	if packet.phase == "question" and app.state.state == "Lobby" and app.page == "lobby" and onFloor() then
		Sound.play("slide")
	end
end

local function send(app: any, action: string, q: any, value: string?)
	app.send("QuizPlaza", action, q.token, value)
end

-- The answer field. Returns what keeps it up to date.
local function field(app: any, card: Frame, w: number, q: any, typing: (boolean) -> ()): () -> ()
	local slot = UI.box(card, 6, 50, w - 102, 42, UI.white, 12)
	local border = UI.outline(slot, 2)
	local box = Instance.new("TextBox")
	box.Name = "QuizGuess"
	box.ClearTextOnFocus = false
	box.MultiLine = false
	box.FontFace = UI.font
	box.TextColor3 = UI.ink
	box.TextSize = 17
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.PlaceholderText = "제목 입력 (" .. q.length .. "글자)"
	box.PlaceholderColor3 = UI.muted
	box.BackgroundTransparency = 1
	box.ClipsDescendants = true
	box.Text = q.draft or ""
	UI.place(box, 10, 2, w - 180, 38)
	box.Parent = slot
	local pill = UI.box(slot, w - 164, 6, 56, 30, UI.faint, 15)
	local near = UI.text(pill, "", 2, 0, 52, 30, 17)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local value = box.Text
		if #value > 240 then
			box.Text = string.sub(value, 1, (utf8.offset(value, 0, 241) or 1) - 1)
			return
		end
		q.draft = value
	end)
	local sent = 0
	local function submit()
		local value = box.Text:gsub("　", "")
		if app.quizBoard ~= q or q.place or not value:find("[^%s!,%.%?]") then
			return
		end
		-- The server counts one guess per moment. Two quick presses of one button are one guess.
		if os.clock() - sent < Config.QuizPlaza.Gap + 0.05 then
			return
		end
		sent = os.clock()
		send(app, "guess", q, value)
	end
	box.Focused:Connect(function()
		border.Color = UI.ink2
		typing(true)
	end)
	box.FocusLost:Connect(function(enter)
		border.Color = UI.ink
		typing(false)
		if enter then
			submit()
			-- With a real keyboard, stay ready for the next guess.
			if Input.KeyboardEnabled and not Input.TouchEnabled then
				task.defer(function()
					if box.Parent and app.quizBoard == q and not q.place then
						box:CaptureFocus()
					end
				end)
			end
		end
	end)
	local button = UI.button(card, "제출", w - 90, 49, 84, 44, UI.gold, submit)
	local tries, done = -1, false
	return function()
		if tries ~= (q.tries or 0) then
			tries = q.tries or 0
			local value = q.last or q.near
			pill.Visible = value ~= nil
			if value then
				near.Text = value .. "%"
				pill.BackgroundColor3 = heat(value)
				if not app.settings.reduce then
					Effects.pop(pill, 0.7)
				end
			end
		end
		if q.place and not done then
			done = true
			box:ReleaseFocus()
			box.Visible = false
			button.Visible = false
			pill.Visible = false
			UI.place(slot, 6, 50, w - 12, 42)
			slot.BackgroundColor3 = medals[q.place] or UI.mint
			local cheer = if q.place == 1
				then "정답! 내가 1등이에요"
				else "정답! " .. q.place .. "등이에요"
			UI.text(slot, cheer, 8, 0, w - 28, 42, 20)
			if not app.settings.reduce then
				Effects.confetti(card, w / 2, 0, 190)
			end
		end
	end
end

-- Two short lines and the buttons that fit the moment. Returns whether it is showing.
function Board.strip(app: any, layout: any, down: number, menus: { GuiObject }): () -> boolean
	local r = layout.queue
	local holder = UI.box(app.root, 0, 0, app.w, app.h, nil)
	holder.Name = "QuizStrip"
	holder.Visible = false
	local go = layout.together
	local visit = UI.button(app.root, "", go.x, go.y + down, go.w, go.h, UI.lilac, function()
		app.send("QuizPlaza", "visit")
	end)
	visit.Name = "다 같이 퀴즈"
	local leave = UI.button(app.root, "일어나기", app.w - 116, layout.menuY, 108, layout.size, UI.white, function()
		local human = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if human then
			human.Sit = false
		end
	end)
	leave.Visible = false
	local caption = UI.text(visit, "다 같이 퀴즈", 6, 3, go.w - 12, 20, 16)
	local people = UI.text(visit, "", 6, 21, go.w - 12, 16, 12, UI.ink2)
	caption.Name = "Title"
	local peek: Frame? = nil
	local checked, counted = 0, -1
	local seen: any = nil
	local wasLiked = false
	local writing = false
	local badge: Frame, mark: TextLabel, status: TextLabel, tip: TextLabel
	local refresh: (() -> ())? = nil
	local place: () -> () = function() end
	local function build(q: any)
		holder:ClearAllChildren()
		peek, refresh, writing = nil, nil, false
		local asking = q ~= nil and q.phase == "question"
		local open = asking and not q.mine and not q.hidden
		local a = if open then layout.answer else r
		local dock = UI.box(holder, a.x, a.y, a.w, a.h, nil)
		local card = UI.card(dock, 0, 0, a.w, a.h, UI.paper, 16)
		local real = q ~= nil and q.source ~= "bot" and not q.mine and not q.hidden and q.pixels ~= nil
		local like = real and q.phase == "result"
		local right = a.w - 4
		if real and (asking or like) then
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
		local small: Frame? = nil
		if q ~= nil and q.pixels then
			local box = UI.box(holder, 0, 0, app.w, app.h, nil)
			box.Name = "QuizPeek"
			paint(app, box, q, layout.peek.x, layout.peek.y + down, layout.peek.w, layout.peek.h)
			peek = box
			if open then
				local art = layout.typing.art
				small = UI.box(holder, 0, 0, app.w, app.h, nil)
				paint(app, small, q, art.x, art.y, art.w, art.h)
			end
		end
		badge = UI.box(card, 7, 7, 38, 38, UI.faint, 12)
		mark = UI.text(badge, "", 0, 0, 38, 38, 22, UI.ink)
		status = UI.text(card, "", 53, 5, right - 57, 23, 17, nil, true)
		tip = UI.text(card, "", 53, 28, right - 57, 18, 13, UI.ink2, true)
		if open then
			refresh = field(app, card, a.w, q, function(on)
				writing = on and Input.TouchEnabled
				place()
			end)
		end
		place = function()
			dock.Position = if writing
				then UDim2.fromOffset(layout.typing.x, layout.typing.y)
				else UDim2.fromOffset(a.x, a.y)
			holder.ZIndex = if writing then 30 else 1
			if small then
				small.Visible = writing
			end
			if peek then
				peek.Visible = not writing and not sheetInView()
			end
		end
		place()
	end
	-- A long clue or title takes two smaller lines.
	local function say(value: string)
		if status.Text == value then
			return
		end
		local wordy = (utf8.len(value) or 0) > 16
		status.TextWrapped = wordy
		UI.place(status, 53, if wordy then 1 else 5, status.Size.X.Offset, if wordy then 31 else 23)
		UI.place(tip, 53, if wordy then 32 else 28, tip.Size.X.Offset, if wordy then 15 else 18)
		status.Text = value
		UI.fit(status, if wordy then 13 else 17)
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
					people.Text = if n > 0 then n .. "명이 풀고 있어요" else "눌러서 바로 앉기"
				end
			elseif peek then
				peek.Visible = not writing and not sheetInView()
			end
		end
		-- From a desk the board has the whole width of the screen, so the menus step aside.
		leave.Visible = filming
		for _, item in ipairs(menus) do
			item.Visible = not filming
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
		if refresh then
			refresh()
		end
		if not q or q.phase == "idle" or q.phase == "pulled" then
			mark.Text, badge.BackgroundColor3 = "?", UI.lilac
			say("그림을 고르고 있어요")
			tip.Text = "곧 큰 종이에 그림이 나와요."
			return true
		end
		local left = math.max(0, math.ceil(q.deadline - workspace:GetServerTimeNow()))
		if q.phase == "question" then
			mark.Text = tostring(left)
			badge.BackgroundColor3 = if left <= 5 then UI.coral else UI.gold
			if q.mine then
				say("내가 그린 그림이에요!")
				tip.Text = "누가 맞힐지 지켜봐요."
			elseif q.hidden then
				say("이 그림은 볼 수 없어요")
				tip.Text = left .. "초 뒤 다음으로 넘어가요."
			else
				say(q.hint)
				local first = q.scores[1]
				tip.Text = if q.place
					then "곧 정답이 나와요."
					elseif first and first.place then first.name .. " 정답! 얼른 써 보세요"
					elseif q.today >= Q.Daily then "오늘 코인 완료, 연습 중"
					else "1등 +" .. Config.QuizPlaza.First .. "코인  ·  비슷할수록 % 가 올라요"
				if left ~= lastCount and left <= 3 and left > 0 then
					Sound.play("count")
				end
			end
		else
			mark.Text = if q.place then tostring(q.place) elseif q.mine then "!" else "-"
			badge.BackgroundColor3 = if q.place then medals[q.place] or UI.mint else UI.faint
			local first = q.scores[1]
			say("정답은 " .. Topics[q.answer])
			local own = if q.mine
				then "내가 그린 그림이에요!"
				elseif q.place == 1 then (if (app.quizStreak or 0) > 1
					then app.quizStreak .. "연속 1등!"
					else "1등!") .. (if q.paid > 0 then "  +" .. q.paid .. "코인" else "")
				elseif q.place then q.place .. "등!"
				elseif q.near then (if q.near >= 75 then "아까워요! " else "가장 비슷한 답 ") .. q.near .. "%"
				else "다음 문제에 도전해 보세요"
			tip.Text = own
				.. (if q.place == 1 then "" elseif first and first.place then "  ·  1등 " .. first.name else "")
		end
		lastCount = left
		return true
	end
end

-- Seated at a desk on a wide screen, the camera frames the board over everybody's heads, like a seat in a quiz show.
-- Standing up gives the usual camera back.
local function film(app: any)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local seat = human and human.SeatPart
	local q = app.quizBoard
	local idle = app.state.state == "Lobby" and app.page == "lobby"
	local want = idle
		and seat ~= nil
		and seat.Name == "QuizSeat"
		and q ~= nil
		and q.phase ~= "idle"
		and app.w > app.h * 1.2
	if not camera then
		return
	end
	if not want then
		if filming then
			filming = false
			-- With a page open the page has the camera, and gives it back itself.
			local plaza = app.state.state == "Lobby" or app.state.state == "Queued"
			if plaza and app.page == "lobby" and camera.CameraType == Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Custom
			end
		end
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		if camera.CameraType ~= Enum.CameraType.Custom then
			return
		end
		filming = true
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if not filming then
		return
	end
	-- Pages start below the Roblox bar, the camera at the very top of the screen.
	local screen = camera.ViewportSize
	local at, look = Place.camera(screen.X / screen.Y, (screen.Y - app.h + 4) / screen.Y, 138 / screen.Y)
	camera.CFrame = CFrame.lookAt(at, look)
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
	local function addBot(part: Instance)
		local index = part:GetAttribute("Bot")
		if part:IsA("BasePart") and type(index) == "number" then
			bots[index] = part
		end
	end
	folder = parent
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizBoard"):Connect(addBoard)
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizBot"):Connect(addBot)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawQuizBoard")) do
		addBoard(sheet)
	end
	for _, part in ipairs(CollectionService:GetTagged("HalfDrawQuizBot")) do
		addBot(part)
	end
	RunService.RenderStepped:Connect(function()
		film(app)
	end)
	RunService.Heartbeat:Connect(function()
		local q = app.quizBoard
		local live = q ~= nil and (q.phase == "question" or q.phase == "result")
		local idle = app.state.state == "Lobby" and app.page == "lobby"
		local spot = feet()
		float(app, live and idle and spot ~= nil and Place.distance(spot.X, spot.Z) < Place.near)
		if live then
			local left = math.max(0, q.deadline - workspace:GetServerTimeNow())
			for _, tick in ipairs(clocks) do
				tick(left)
			end
		end
	end)
end

return Board
