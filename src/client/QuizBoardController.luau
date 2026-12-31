--!strict
local T = require(script.Parent.Locale).text
-- The shared quiz as one player sees it: the big sheet, how close everybody is, and the answer field.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(script.Parent.Locale).topics
local Config = require(Shared.Config)
local Place = require(Shared.QuizPlaza)
local Layout = require(Shared.LobbyLayout)
local Renderer = require(script.Parent.CanvasRenderer)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Show = require(script.Parent.QuizShow)
local UI = require(script.Parent.UI)
local Board = {}
local Q = Config.Quiz
-- Pixels per stud: the sheet is always laid out 900 pixels wide.
local density = 900 / Place.board.w

local medals = Show.medals

type Bubble = { gui: BillboardGui, pill: Frame, text: TextLabel, shown: string }
local root: Frame? = nil
local bubbles: { [number]: Bubble } = {}
-- What changes while one picture is up: the clock, the clue and the scores.
local clocks: { (number) -> () } = {}
local folder: Instance? = nil
local filming = false
-- Covers the whole glass, notch and home bar included, as the 3D view does. Camera.ViewportSize leaves those out.
local glass: ScreenGui? = nil
-- While filming: how much of the screen is free beside the board, in pixels.
local margin = 0
-- On an upright screen: where the keyboard and answer row start, in pixels of the safe area, while somebody types.
local ceiling: number? = nil
-- Where the top edge of the board is on an upright screen.
local crest = 0
local scene = ""

local function feet(): Vector3?
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	return if body and body:IsA("BasePart") then body.Position else nil
end

local function onFloor(): boolean
	local spot = feet()
	return spot ~= nil and Place.inside(spot.X, spot.Z)
end

-- On one of the stools here.
local function atDesk(): boolean
	local character = Players.LocalPlayer.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local seat = human and human.SeatPart
	return seat ~= nil and seat.Name == "QuizSeat"
end

-- Every stool has a player on it. Bots give theirs up.
local function full(): boolean
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		local human = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local seat = human and human.SeatPart
		if seat and seat.Name == "QuizSeat" then
			n += 1
		end
	end
	return n >= #Place.desks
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
	return if line.place
		then (if require(script.Parent.Locale).code == "ko" then line.place .. "등" else "#" .. line.place)
		elseif line.near then line.near .. "%"
		else "…"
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
		UI.text(canvas, T("볼 수 없는 그림이에요"), 10, ph / 2 - 40, pw - 20, 80, 44, UI.muted)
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

-- People on the quiz floor, for the lobby menu.
function Board.guests(): number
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
			if pulled then T("다음 그림 가져오는 중") else T("이 그림 뭘까?"),
			20,
			h * 0.52,
			w - 40,
			80,
			64
		)
		UI.text(
			sheet,
			if pulled
				then T("신고된 그림은 가리고 다시 확인해요.")
				else T("앉으면 바로 시작! 먼저 맞히면 1등"),
			20,
			h * 0.68,
			w - 40,
			56,
			36,
			UI.muted
		)
		if not pulled then
			UI.text(sheet, T("빈자리엔 봇이 앉아요"), 20, h * 0.8, w - 40, 40, 26, UI.muted)
		end
		return
	end
	local result = q.phase == "result"
	-- One header for everything there is to read, so the drawing gets the rest: clock, then the clue or the answer.
	local top = 78
	UI.box(sheet, 0, 0, w, top, UI.ink)
	local time = UI.text(sheet, "", 10, 2, 92, top - 4, 58, UI.gold)
	local bar = UI.box(sheet, 0, top, w, 8, UI.mint)
	table.insert(clocks, function(left: number)
		time.Text = tostring(math.ceil(left))
		bar.Size = UDim2.fromOffset(w * math.clamp(left / q.duration, 0, 1), 8)
		bar.BackgroundColor3 = if left <= 5 and not result then UI.coral else UI.mint
	end)
	local function heading(value: string, room: number, color: Color3): TextLabel
		local long = (utf8.len(value) or 0) > 16
		local label = UI.text(sheet, value, 112, 2, room, top - 4, 54, color, true)
		label.AutoLocalize = false
		label.TextWrapped = long
		UI.fit(label, if long then 31 else 54)
		return label
	end
	if not result then
		paint(app, sheet, q, 12, top + 14, w - 24, h - top - 22)
		local clue = heading(q.hint, w - 270, UI.white)
		clue.AutoLocalize = false
		UI.text(sheet, q.length .. T("글자"), w - 150, 2, 138, top - 4, 40, UI.lilac)
		local shown = q.hint
		table.insert(clocks, function()
			if shown ~= q.hint then
				shown = q.hint
				clue.Text = shown
				clue.TextColor3 = UI.gold
			end
		end)
		return
	end
	heading(T("정답은 ") .. Topics[q.answer], w - 130, UI.gold)
	-- The drawing beside the ranking.
	local side = 370
	paint(app, sheet, q, 12, top + 14, w - side - 36, h - top - 26)
	local x, row = w - side - 10, math.floor((h - top - 16) / 5)
	for i, line in ipairs(q.scores) do
		if i > 5 then
			break
		end
		local mine = line.id == Players.LocalPlayer.UserId
		local tall = row - 10
		local slot = UI.box(sheet, x, top + 16 + (i - 1) * row, side, tall, if mine then UI.gold else UI.white, 14)
		UI.outline(slot, if mine then 5 else 2)
		local tint = if line.place then medals[line.place] or UI.mint else UI.faint
		local badge = UI.box(slot, 8, 8, 56, tall - 16, tint, 12)
		UI.text(badge, if line.place then tostring(line.place) else "-", 0, 0, 56, tall - 16, 40)
		UI.text(slot, if mine then T("나") else Show.name(line), 74, 0, side - 192, tall, 36, nil, true)
		local score = if line.place then T("정답!") elseif line.near then line.near .. "%" else "-"
		local tone = if line.place then Color3.fromHex("007A63") else UI.ink2
		UI.text(slot, score, side - 116, 0, 108, tall, 36, tone)
	end
	if #q.scores == 0 then
		UI.text(sheet, T("아무도 안 썼어요"), x, top + 20, side, row, 32, UI.muted)
	end
end

-- How close everybody is, live. Percentages only: typed text stays with whoever typed it.
local function float(app: any, live: boolean)
	local q = app.quizBoard
	local keep: { [number]: boolean } = {}
	local parent = folder
	if live and parent then
		for _, line in ipairs(q.scores or {}) do
			local part = Show.head(line.id)
			if not part or not (line.near or line.place) then
				continue
			end
			keep[line.id] = true
			local b = bubbles[line.id]
			if not b then
				local gui = Instance.new("BillboardGui")
				gui.Name = "QuizScore"
				local w = 60
				gui.Size = UDim2.fromOffset(w + 6, 34)
				gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
				gui.AlwaysOnTop = true
				gui.ResetOnSpawn = false
				gui.MaxDistance = 130
				gui.Parent = parent
				local pill = UI.box(gui, 3, 3, w, 28, UI.white, 14)
				UI.outline(pill, 2.5)
				b = { gui = gui, pill = pill, text = UI.text(pill, "", 2, 0, w - 4, 28, 17), shown = "" }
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

function Board.receive(app: any, packet: any)
	if packet.phase == "react" then
		Show.react(app, folder, packet.id, packet.name, packet.face)
		return
	end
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
	if same then
		packet.sent = before.sent
		if not packet.pixels and not packet.hidden then
			packet.pixels = before.pixels
		end
	end
	app.quizBoard = packet
	if packet.phase == "result" and not packet.mine and not packet.hidden then
		app.quizStreak = if packet.place == 1 then (app.quizStreak or 0) + 1 else 0
	end
	draw(app)
	Show.chatter(app, folder)
	if packet.phase == "question" and app.state.state == "Lobby" and app.page == "lobby" and onFloor() then
		Sound.play("slide")
	end
end

local function send(app: any, action: string, q: any, value: string?)
	app.send("QuizPlaza", action, q.token, value)
end

-- The answer row: what you type, how close it was, and the button. `size` fits it to a new width.
-- Returns what keeps it up to date.
local function field(app: any, card: Frame, w: number, q: any, typing: (boolean) -> ()): (() -> (), (number) -> ())
	local slot = UI.box(card, 4, 4, w - 98, 44, UI.white, 13)
	local border = UI.outline(slot, 2)
	local box = Instance.new("TextBox")
	box.Name = "QuizGuess"
	box.AutoLocalize = false
	box.ClearTextOnFocus = false
	box.MultiLine = false
	box.FontFace = UI.font
	box.TextColor3 = UI.ink
	box.TextSize = 19
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.PlaceholderText = if q.today >= Q.Daily
		then T("뭘까?")
		else T("뭘까? 1등은 ") .. Config.QuizPlaza.First .. T("코인")
	box.PlaceholderColor3 = UI.muted
	box.BackgroundTransparency = 1
	box.ClipsDescendants = true
	box.Text = q.draft or ""
	UI.place(box, 12, 2, w - 180, 40)
	box.Parent = slot
	local pill = UI.box(slot, w - 164, 6, 60, 32, UI.faint, 16)
	local near = UI.text(pill, "", 2, 0, 56, 32, 19)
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
		q.sent = value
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
	local button = UI.button(card, T("제출"), w - 88, 4, 84, 44, UI.gold, submit)
	-- An answer that is in can still be changed until the time is up.
	local caption = button:FindFirstChildOfClass("TextLabel")
	local tries, done = -1, false
	local function size(width: number)
		w = width
		UI.place(slot, 4, 4, if done then w - 8 else w - 98, 44)
		UI.place(box, 12, 2, w - 180, 40)
		pill.Position = UDim2.fromOffset(w - 164, 6)
		-- Buttons are placed by their middle.
		button.Position = UDim2.fromOffset(w - 46, 26)
	end
	return function()
		if tries ~= (q.tries or 0) then
			tries = q.tries or 0
			local value = q.last or q.near
			pill.Visible = value ~= nil
			if caption then
				caption.Text = if value then T("수정") else T("제출")
			end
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
			-- A field that is only hidden can keep the keyboard, and with it the jump key.
			box:ReleaseFocus()
			box:Destroy()
			button.Visible = false
			pill.Visible = false
			UI.place(slot, 4, 4, w - 8, 44)
			slot.BackgroundColor3 = medals[q.place] or UI.mint
			local cheer = if q.place == 1 then T("정답! 내가 1등!") else T("정답! ") .. q.place .. T("등!")
			UI.text(slot, cheer, 8, 0, w - 24, 44, 22)
			if not app.settings.reduce then
				Effects.confetti(card, w / 2, 0, 190)
			end
		end
	end,
		size
end

-- The clock and the clue in one dark bar, for the picture on the screen itself. The big sheet has its own.
local function clueBar(parent: Instance, q: any, x: number, y: number, w: number, h: number): (number) -> ()
	local bar = UI.box(parent, x, y, w, h, UI.ink, 12)
	local time = UI.text(bar, "", 4, 0, 46, h, 25, UI.gold)
	local clue = UI.text(bar, "", 52, 1, w - 122, h - 2, 24, UI.white, true)
	clue.AutoLocalize = false
	UI.text(bar, q.length .. T("글자"), w - 68, 0, 62, h, 18, UI.lilac)
	local shown = ""
	return function(left: number)
		time.Text = tostring(left)
		if shown ~= q.hint then
			shown = q.hint
			local long = (utf8.len(shown) or 0) > 13
			clue.TextWrapped = long
			clue.Text = shown
			UI.fit(clue, if long then 17 else 24)
		end
	end
end

-- Everybody's best beside the board, for when it fills the view and nobody's head is in the picture.
local function standings(parent: Instance, q: any): (number, number, number) -> ()
	local rows: { { box: Frame, name: TextLabel, score: TextLabel } } = {}
	local shown: any = nil
	return function(x: number, y: number, w: number)
		local fits = w >= 74
		if fits and #rows == 0 then
			for i = 1, 4 do
				local box = UI.box(parent, x, y + (i - 1) * 49, w, 43, UI.paper, 11)
				UI.outline(box, 2)
				local name = UI.text(box, "", 5, 1, w - 10, 18, 14)
				rows[i] = { box = box, name = name, score = UI.text(box, "", 5, 18, w - 10, 23, 20) }
			end
			shown = nil
		end
		for i, row in ipairs(rows) do
			local line = q.scores[i]
			row.box.Visible = fits and line ~= nil
			if line and shown ~= q.scores then
				row.name.Text = if line.id == Players.LocalPlayer.UserId then T("나") else Show.name(line)
				row.score.Text = standing(line)
				row.box.BackgroundColor3 = if line.place
					then medals[line.place] or UI.mint
					elseif line.near then heat(line.near)
					else UI.paper
			end
		end
		shown = q.scores
	end
end

-- Two short lines and the buttons that fit the moment. Returns whether it is showing.
function Board.strip(app: any, layout: any, down: number, menus: { GuiObject }): () -> boolean
	local holder = UI.box(app.root, 0, 0, app.w, app.h, nil)
	holder.Name = "QuizStrip"
	holder.Visible = false
	local leave = UI.button(app.root, T("일어나기"), app.w - 98, layout.menuY, 92, layout.size, UI.white, function()
		local human = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if human then
			human.Sit = false
		end
	end)
	leave.Visible = false
	local peek: Frame? = nil
	local checked = 0
	local seen: any = nil
	local wasLiked = false
	local writing = false
	local badge: Frame, mark: TextLabel, status: TextLabel, tip: TextLabel
	local refresh: (() -> ())? = nil
	local ranks: ((number, number, number) -> ())? = nil
	local bars: { (number) -> () } = {}
	local overlay: ((boolean) -> ())? = nil
	local chips: ((any) -> ())? = nil
	local countdown: ((boolean, number) -> ())? = nil
	local place: () -> () = function() end
	local cover: () -> boolean = sheetInView
	local filmed = false
	local join = UI.button(
		app.root,
		T("앉아서 맞히기"),
		layout.answer.x + layout.answer.w / 2 - 95,
		layout.answer.y,
		190,
		50,
		UI.gold,
		function()
			app.send("QuizPlaza", "visit")
		end
	)
	join.Visible = false
	local note = UI.text(join, T("빈자리엔 봇이 앉아요"), -20, -22, 230, 18, 13, UI.white)
	UI.sticker(note, 2)
	-- Typing on the glass covers the lower half. If the keyboard never says where it starts, take a little over half.
	local function edge(): number
		local whole = app.h + layout.rise
		local guess = whole * (if layout.tall then 0.55 else 0.48) - layout.rise
		local at = Input.OnScreenKeyboardVisible and Input.OnScreenKeyboardPosition.Y or 0
		return if at > whole * 0.25 and at < whole then math.floor(at - layout.rise) else math.floor(guess)
	end
	-- iPhones push the whole picture up until the answer box, where it was when it got tapped, clears the keyboard.
	-- Positions still count from the top of the picture, so that top is this far out of view.
	local function pushed(): number
		local whole = app.h + layout.rise
		local at = Input.OnScreenKeyboardVisible and Input.OnScreenKeyboardPosition.Y or 0
		if at <= whole * 0.25 or at >= whole then
			return 0
		end
		local size = Input.OnScreenKeyboardSize.Y
		if size < whole * 0.2 or size > whole * 0.8 then
			size = whole * (if layout.tall then 0.4 else 0.57)
		end
		local shift = math.floor(at + size - whole)
		return if shift > 12 then math.min(shift, math.floor(at - 150)) else 0
	end
	-- Moving before the keyboard has settled would put the box where it is about to scroll away.
	local settled = false
	local function build(q: any)
		holder:ClearAllChildren()
		peek, refresh, ranks, writing = nil, nil, nil, false
		overlay, chips, countdown = nil, nil, nil
		table.clear(bars)
		local asking = q ~= nil and q.phase == "question"
		local open = asking and not q.mine and not q.hidden
		local a = layout.answer
		local dock = UI.box(holder, a.x, a.y, a.w, a.h, nil)
		local card = UI.card(dock, 0, 0, a.w, a.h, UI.paper, 16)
		local real = q ~= nil and q.source ~= "bot" and not q.mine and not q.hidden and q.pixels ~= nil
		local like = real and q.phase == "result"
		local right = a.w - 4
		local function report()
			app.confirm(T("이 그림을 숨기고 다시 심사를 요청할까요?"), function()
				if app.quizBoard and app.quizBoard.token == q.token then
					send(app, "report", q)
				end
			end)
		end
		local flag: TextButton? = nil
		if real and asking then
			-- Out of the way of the answer, at the edge of the screen.
			flag = UI.button(holder, T("신고"), 8, a.y - 54, 58, 44, UI.white, report)
		elseif like then
			right -= 60
			UI.button(card, T("신고"), right, 4, 60, 44, UI.white, report)
			right -= 77
			UI.button(
				card,
				if q.liked then T("완료") else T("추천"),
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
		local wide = q ~= nil and q.mode == 2 and q.pixels ~= nil and buffer.len(q.pixels) ~= 16384
		-- The picture on the screen itself, with the clue under it, or beside it while typing sideways.
		local function poster(art: any, bar: any): Frame
			local box = UI.box(holder, 0, 0, app.w, app.h, nil)
			paint(app, box, q, art.x, art.y, art.w, art.h)
			if asking then
				local at = bar or { x = art.x - 5, y = art.y + art.h + 5, w = art.w + 10 }
				table.insert(bars, clueBar(box, q, at.x, at.y, at.w, layout.head - 4))
			end
			return box
		end
		if q ~= nil and q.pixels then
			local p = layout.peek
			local pw = if wide then math.min(p.w, p.h * 2) else math.min(p.w, p.h)
			local ph = if wide then pw / 2 else pw
			local px = if layout.tall then (app.w - pw) / 2 else p.x
			peek = poster({ x = px, y = p.y + down, w = pw - 10, h = ph - 10 }, nil)
			peek.Name = "QuizPeek"
		end
		badge = UI.box(card, 6, 6, 40, 40, UI.faint, 12)
		mark = UI.text(badge, "", 0, 0, 40, 40, 24, UI.ink)
		status = UI.text(card, "", 54, 4, right - 58, 25, 19, nil, true)
		tip = UI.text(card, "", 54, 28, right - 58, 20, 15, UI.ink2, true)
		local size: ((number) -> ())? = nil
		if open then
			badge.Visible, status.Visible, tip.Visible = false, false, false
			refresh, size = field(app, card, a.w, q, function(on)
				if on then
					writing = Input.TouchEnabled
					settled = Input.OnScreenKeyboardVisible
					task.delay(0.7, function()
						if writing and not settled and holder.Parent then
							settled = true
							place()
						end
					end)
					place()
					return
				end
				-- A press on the button ends the typing too. The button stays put until that press is over.
				task.delay(0.2, function()
					local focus = Input:GetFocusedTextBox()
					if holder.Parent and not (focus and focus:IsDescendantOf(holder)) then
						writing = false
						place()
					end
				end)
			end)
		end
		local side: Frame? = nil
		if q ~= nil and (asking or q.phase == "result") then
			-- Three faces to react with, above the jump button. Upright they share a row with the people who have answered.
			side = UI.box(holder, 0, 0, app.w, app.h, nil)
			local tray = UI.box(side, app.w - 218, if layout.tall then a.y - 92 else a.y - 214, 210, 34, nil)
			app.quizTray = tray
			if layout.tall then
				Show.reactions(app, side, app.w - 148, a.y - 54, true)
			else
				Show.reactions(app, side, app.w - 52, a.y - 174, false)
			end
		end
		if asking then
			ranks = standings(holder, q)
			if layout.tall then
				chips = Show.turnedIn(side :: Frame, 72, a.y - 52, app.w - 148 - 72 - 8)
			end
			local pill = UI.box(holder, app.w / 2 - 92, 0, 184, 38, UI.ink, 19)
			UI.outline(pill, 2.5, UI.gold)
			local words = UI.text(pill, "", 8, 0, 168, 38, 20, UI.white)
			local opening = false
			-- The time in words over the board. Once somebody is right it counts down to the answers.
			countdown = function(on, left)
				if q.bell == nil then
					q.bell = q.deadline
				end
				local soon = q.deadline < q.bell - 0.05
				local y = if filming and layout.tall then crest - 46 elseif soon and not writing then a.y - 44 else -999
				pill.Visible = on and (soon or layout.tall) and y > -20 and not (writing and y < 0)
				if not pill.Visible then
					return
				end
				pill.Position = UDim2.fromOffset(app.w / 2 - 92, y)
				words.Text = if soon
					then string.format(T("공개까지 %.1f초"), left)
					else string.format(T("남은 시간 %d초"), math.ceil(left))
				if soon and not opening then
					opening = true
					pill.BackgroundColor3 = Color3.fromHex("E4572E")
					if not app.settings.reduce then
						Effects.pop(pill, 0.7)
					end
				end
			end
		elseif q ~= nil and q.phase == "result" and not q.hidden then
			dock.ZIndex = 5
			overlay = Show.hud(app, q, holder, if layout.tall then a.y - 92 else a.y - 4, layout.rise)
		end
		local typed: string? = nil
		-- The board spans an upright screen, which is as large as two halves get. A square still shows larger by itself.
		local function covered(): boolean
			if filming and not asking then
				return true
			elseif filming and layout.tall then
				return wide
			end
			return sheetInView()
		end
		cover = covered
		place = function()
			local shift = pushed()
			local fit = if writing
					and settled
					and open
				then Layout.typing(app.w, layout.tall, layout.rise, edge(), wide, shift)
				else nil
			local onBoard = filming and layout.tall and wide and shift == 0
			local row = if fit then (if onBoard then edge() - a.h - 8 else fit.bar.y) else a.y
			ceiling = if fit and onBoard then row else nil
			local w = if fit then fit.bar.w else a.w
			dock.Position = UDim2.fromOffset(if fit then fit.bar.x else a.x, row)
			-- The card and its shadow are the only two pieces that span the row.
			for _, piece in ipairs(dock:GetChildren()) do
				if piece:IsA("Frame") then
					piece.Size = UDim2.fromOffset(w, a.h)
				end
			end
			if size then
				size(w)
			end
			holder.ZIndex = if writing then 30 else 1
			if flag then
				flag.Visible = not writing
			end
			if side then
				side.Visible = not writing
			end
			if fit and q.pixels and not onBoard then
				-- Drawn once for each height of the keyboard.
				local key = fit.art.w .. "/" .. fit.art.h
				if typed ~= key then
					typed = key
					if small then
						small:Destroy()
					end
					small = poster(
						{ x = fit.art.x + 5, y = fit.art.y + 5, w = fit.art.w - 10, h = fit.art.h - 10 },
						fit.head
					)
					-- The big board behind it has the same picture and clue. Dark, it does not read twice.
					local shade = UI.box(small, -200, -200, app.w + 400, app.h + 400, UI.ink)
					shade.BackgroundTransparency = 0.35
					shade.ZIndex = -1
				end
			end
			if small then
				small.Visible = fit ~= nil and not onBoard
			end
			if peek then
				peek.Visible = not writing and not covered()
			end
		end
		place()
	end
	-- A long title takes two smaller lines.
	local function say(value: string)
		if status.Text == value then
			return
		end
		local wordy = (utf8.len(value) or 0) > 13
		status.TextWrapped = wordy
		UI.place(status, 54, if wordy then 1 else 4, status.Size.X.Offset, if wordy then 32 else 25)
		UI.place(tip, 54, if wordy then 33 else 28, tip.Size.X.Offset, if wordy then 17 else 20)
		UI.fit(tip, if wordy then 14 else 15)
		status.AutoLocalize = false
		status.Text = value
		UI.fit(status, if wordy then 14 else 19)
	end
	for _, name in ipairs({ "OnScreenKeyboardPosition", "OnScreenKeyboardSize", "OnScreenKeyboardVisible" }) do
		Input:GetPropertyChangedSignal(name):Connect(function()
			if writing and holder.Parent and Input.OnScreenKeyboardVisible then
				settled = true
				place()
			end
		end)
	end
	local lastCount = -1
	return function(): boolean
		local show = onFloor()
		-- Somebody passing through gets a way to join in. The answer row waits at the desks, unless those are all taken.
		local seated = show and (atDesk() or full())
		holder.Visible = seated
		join.Visible = show and not seated
		if os.clock() - checked > 0.3 then
			checked = os.clock()
			if peek then
				peek.Visible = not writing and not cover()
			end
		end
		-- From a desk the board has the whole width of the screen, so the menus step aside.
		leave.Visible = filming and not writing
		for _, item in ipairs(menus) do
			item.Visible = not filming
		end
		if not seated then
			return show
		end
		local q = app.quizBoard
		local liked = q ~= nil and q.liked == true
		if seen == nil or seen ~= (q or false) or liked ~= wasLiked then
			seen, wasLiked = q or false, liked
			build(q)
		end
		if filmed ~= filming then
			filmed = filming
			place()
		end
		if refresh then
			refresh()
		end
		if not q or q.phase == "idle" or q.phase == "pulled" then
			mark.Text, badge.BackgroundColor3 = "?", UI.lilac
			say(T("그림 고르는 중"))
			tip.Text = T("잠깐만!")
			return true
		end
		local exact = math.max(0, q.deadline - workspace:GetServerTimeNow())
		local left = math.ceil(exact)
		if overlay then
			overlay(filming)
		end
		if chips then
			chips(q.scores)
		end
		if countdown then
			countdown(true, exact)
		end
		if q.phase == "question" then
			mark.Text = tostring(left)
			badge.BackgroundColor3 = if left <= 5 then UI.coral else UI.gold
			for _, tick in ipairs(bars) do
				tick(left)
			end
			if ranks then
				-- Under the Roblox buttons, up to the edge of the board.
				ranks(6, 4, if filming and not writing then math.min(margin - 14, 170) else 0)
			end
			if q.mine then
				say(T("내 그림이다!"))
				tip.Text = T("누가 맞힐까?")
			elseif q.hidden then
				say(T("볼 수 없는 그림"))
				tip.Text = left .. T("초 뒤 다음 그림")
			elseif left ~= lastCount and left <= 3 and left > 0 and not q.place then
				Sound.play("count")
			end
		else
			mark.Text = if q.place then tostring(q.place) elseif q.mine then "!" else "-"
			badge.BackgroundColor3 = if q.place then medals[q.place] or UI.mint else UI.faint
			local first = q.scores[1]
			local own = if q.mine
				then T("내 그림이다!")
				elseif q.place == 1 then (if (app.quizStreak or 0) > 1
					then app.quizStreak .. T("연속 1등!")
					else T("1등!")) .. (if q.paid > 0 then "  +" .. q.paid .. T("코인") else "")
				elseif q.place then q.place .. T("등!")
				elseif q.near then (if q.near >= 75 then T("아깝다! ") else T("최고 ")) .. q.near .. "%"
				else T("다음 판엔 꼭!")
			local other = if q.place ~= 1 and first and first.place then T("1등은 ") .. Show.name(first) else ""
			-- From a desk the answer is in big letters on the board already.
			say(if filming then own else T("정답은 ") .. Topics[q.answer])
			tip.Text = if filming
				then (if other == "" then T("다음 그림 가자!") else other)
				elseif other == "" then own
				else own .. "  ·  " .. other
		end
		lastCount = left
		return true
	end
end

-- Seated at a desk, the camera frames the board, like a seat in a quiz show.
-- Standing up gives the usual camera back.
local function film(app: any, step: number)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	local seat = human and human.SeatPart
	local q = app.quizBoard
	local idle = app.state.state == "Lobby" and app.page == "lobby"
	local want = idle and seat ~= nil and seat.Name == "QuizSeat" and q ~= nil and q.phase ~= "idle"
	if not camera then
		return
	end
	if not want then
		if filming then
			filming = false
			scene = ""
			camera.FieldOfView = 70
			-- With a page open the page has the camera, and gives it back itself.
			local plaza = app.state.state == "Lobby" or app.state.state == "Queued"
			if plaza and app.page == "lobby" and camera.CameraType == Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Custom
			end
		end
		return
	end
	local fresh = false
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		fresh = true
		if camera.CameraType ~= Enum.CameraType.Custom then
			return
		end
		filming = true
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if not filming then
		return
	end
	-- The board fills the height above the answer row. When the answer is out, first a look at who got it,
	-- then back to the board for the ranking.
	local screen = if glass and glass.AbsoluteSize.Y > 1 then glass.AbsoluteSize else camera.ViewportSize
	local inset = if glass then app.root.AbsolutePosition.Y - glass.AbsolutePosition.Y else screen.Y - app.h
	-- After a question the show has the camera first. Each part of it starts with a cut, as on television.
	if not app.settings.reduce and not q.hidden then
		local part, at, look = Show.camera(q, screen.X / screen.Y)
		if q.phase ~= "result" then
			part = ""
		end
		if scene ~= part then
			fresh = true
			scene = part
		end
		if at and look then
			local goal = CFrame.lookAt(at, look)
			margin = 0
			camera.FieldOfView = 70
			camera.CFrame = if fresh then goal else camera.CFrame:Lerp(goal, 1 - math.exp(-6 * step))
			return
		end
	end
	if screen.X < screen.Y then
		-- Upright: the board across the top half with the desks under it, higher while the keyboard is up.
		local tall = screen.X * (Place.board.h + 5) / (Place.board.w + 4)
		local across = Place.within(seat.Position.X, seat.Position.Z)
		local middle = math.min(screen.Y * 0.38, (ceiling or math.huge) + inset - 6 - tall / 2)
		middle = math.max(middle, inset + 4 + tall / 2)
		local at, look, view = Place.upright(screen.X / screen.Y, middle / screen.Y, across)
		local goal = CFrame.lookAt(at, look)
		margin = 0
		crest = middle - tall / 2 - inset
		camera.FieldOfView = view
		camera.CFrame = if fresh or app.settings.reduce then goal else camera.CFrame:Lerp(goal, 1 - math.exp(-7 * step))
		return
	end
	camera.FieldOfView = 70
	local at, look, share = Place.camera(screen.X / screen.Y, 2 / screen.Y, (screen.Y - inset - app.h + 74) / screen.Y)
	margin = (app.w - screen.X * share) / 2
	local goal = CFrame.lookAt(at, look)
	camera.CFrame = if fresh or app.settings.reduce then goal else camera.CFrame:Lerp(goal, 1 - math.exp(-7 * step))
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
			Show.friend(index, part)
		end
	end
	folder = parent
	local whole = Instance.new("ScreenGui")
	whole.Name = "QuizGlass"
	whole.ScreenInsets = Enum.ScreenInsets.None
	whole.ResetOnSpawn = false
	whole.Parent = parent
	glass = whole
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizBoard"):Connect(addBoard)
	CollectionService:GetInstanceAddedSignal("HalfDrawQuizBot"):Connect(addBot)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawQuizBoard")) do
		addBoard(sheet)
	end
	for _, part in ipairs(CollectionService:GetTagged("HalfDrawQuizBot")) do
		addBot(part)
	end
	RunService.RenderStepped:Connect(function(step)
		film(app, step)
	end)
	RunService.Heartbeat:Connect(function()
		local q = app.quizBoard
		local live = q ~= nil and (q.phase == "question" or q.phase == "result")
		local idle = app.state.state == "Lobby" and app.page == "lobby"
		local spot = feet()
		-- Whoever stands around sees the sheet through these, so during a question they are for the desks.
		-- Afterwards the answers stand on the desks.
		local clear = q ~= nil and (q.phase ~= "question" or not atDesk())
		local near = idle and spot ~= nil and Place.distance(spot.X, spot.Z) < Place.near
		float(app, live and near and not clear)
		Show.step(app, near)
		if live then
			local left = math.max(0, q.deadline - workspace:GetServerTimeNow())
			for _, tick in ipairs(clocks) do
				tick(left)
			end
		end
	end)
end

return Board
