--!strict
local T = require(script.Parent.Locale).text
local UI = require(script.Parent.UI)
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(script.Parent.LocalCatalog)
local Config = require(Shared.Config)
local LobbyLayout = require(Shared.LobbyLayout)
local Challenge = require(Shared.Challenge)
local TopicRules = require(Shared.TopicRules)
local Topics = require(script.Parent.Locale).topics
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local QuizBoard = require(script.Parent.QuizBoardController)
local Exhibit = require(script.Parent.ExhibitController)
local Lobby = {}

local function play(app: any, event: string, mode: number)
	if app.profile and app.profile.playOpen then
		app.send(event, mode)
	else
		app.toast(
			if app.profile
				then T("공개 전 안전 설정을 확인해 주세요.")
				else T("프로필을 연결하고 있어요.")
		)
	end
end

-- Walking into a portal is the main way in. These start the same round from anywhere with the right thumb.
local function startButton(app: any, spot: any, mode: number): (number, boolean) -> ()
	local color = if mode == 2 then UI.coral else UI.mint
	local main = UI.button(app.root, mode .. T("인 시작"), spot.x, spot.y, spot.w, spot.h, color, function()
		-- These come up under the finger that just left the queue, so a double tap must not join again.
		if os.clock() - (app.leftAt or 0) > 1 then
			play(app, "QueueJoin", mode)
		end
	end)
	main.Name = mode .. "인 시작"
	-- A count appears only while somebody waits, so it reads as an invitation.
	local badge = UI.box(main, spot.w - 48, -13, 54, 22, UI.ink, 11)
	badge.Name = "Waiting"
	UI.outline(badge, 1.5, UI.white)
	local label = UI.text(badge, "", 2, 0, 50, 22, 13, UI.white)
	return function(count: number, shown: boolean)
		main.Visible = shown
		badge.Visible = count > 0
		label.Text = count .. T("명 대기")
	end
end

-- Admins keep a look on while they walk around, so changing or dropping it stays one tap away.
local function borrowBanner(app: any): (() -> ())?
	local names: { string } = {}
	for _, kind in ipairs(Catalog.kinds) do
		local item = Catalog.byId[app.borrowed[kind]]
		if item then
			table.insert(names, item.label)
		end
	end
	if #names == 0 then
		return nil
	end
	local layout = LobbyLayout.compute(app.w, app.h, app.free, Input.TouchEnabled)
	local width = math.min(300, app.w - 24)
	local x = if app.w >= 570 then 12 else app.w - width - 12
	local y = if app.w >= 570 then math.max(8, layout.moneyY + 44) else layout.y
	local card = UI.card(app.root, x, y, width, 58, UI.paper, 18)
	card.Name = "Borrowed"
	local label = if #names > 1 then string.format(T("%s 외 %d개"), names[1], #names - 1) else names[1]
	UI.text(card, label, 12, 7, width - 160, 24, 16, nil, true)
	UI.text(card, T("입어보는 중"), 12, 30, width - 160, 20, 14, UI.muted, true)
	UI.button(card, T("바꾸기"), width - 144, 8, 70, 42, UI.gold, function()
		app.adminTab, app.adminItem = 4, nil
		app.open("admin")
	end)
	UI.button(card, T("벗기"), width - 69, 8, 60, 42, UI.white, function()
		app.send("Admin", "wear", "", false)
	end)
	return function() end
end

-- Counts down while a borrowed item is worn, then offers the shop.
local function trialBanner(app: any): (() -> ())?
	local trial = app.trial
	local item = trial and Catalog.byId[trial.id]
	if not trial or not item then
		return nil
	end
	local layout = LobbyLayout.compute(app.w, app.h, app.free, Input.TouchEnabled)
	local width = math.min(300, app.w - 24)
	local x = if app.w >= 570 then 12 else app.w - width - 12
	local y = if app.w >= 570 then math.max(8, layout.moneyY + 44) else layout.y
	local card = UI.card(app.root, x, y, width, 58, UI.paper, 18)
	card.Name = "Trial"
	local icon = UI.box(card, 8, 8, 42, 42, Color3.fromHex(item.tint), 12)
	UI.mark(icon, Stage.marks[item.kind], 9, 9, 24)
	local line = UI.text(card, "", 58, 7, width - 146, 24, 16, nil, true)
	local small = UI.text(card, "", 58, 30, width - 146, 20, 14, UI.muted, true)
	UI.button(card, T("상점"), width - 80, 8, 70, 42, UI.gold, function()
		app.trial = if trial.ends > 0 then trial else nil
		app.open("shop", item.id)
	end)
	return function()
		if trial.ends > 0 then
			local left = math.max(0, math.ceil(trial.ends - workspace:GetServerTimeNow()))
			line.Text = item.label
			small.Text = T("입어보는 중 · ") .. left .. T("초")
		else
			line.Text = T("마음에 들었나요?")
			small.Text = item.label
			if os.clock() > trial.till then
				app.trial = nil
				app.render()
			end
		end
	end
end

-- Three buttons along the top. Both quizzes sit behind one, and the pages opened less often behind another.
local function topMenu(app: any, r: any): ({ GuiObject }, () -> ())
	local menus: { GuiObject } = {}
	local function top(index: number, caption: string, color: Color3, mark: string, action: () -> ()): TextButton
		local x = r.menuX + (index - 1) * (r.size + r.gap)
		local button = UI.button(app.root, caption, x, r.menuY, r.size, r.size, color, action, mark)
		table.insert(menus, button)
		return button
	end
	local function toggle(name: string): () -> ()
		return function()
			app.drawer = if app.drawer == name then nil else name
			app.render()
		end
	end
	local function go(page: string): () -> ()
		return function()
			app.open(page)
		end
	end
	local quiz = top(1, T("퀴즈"), UI.lilac, "quiz", toggle("quizzes"))
	top(2, T("상점"), UI.gold, "shop", go("shop"))
	local more = top(3, T("메뉴"), UI.paper, "menu", toggle("more"))
	-- How many people are at the shared quiz right now, as an invitation.
	local badge = UI.box(quiz, r.size - 15, -6, 22, 18, UI.ink, 9)
	badge.Name = "Guests"
	UI.outline(badge, 1.5, UI.white)
	local number = UI.text(badge, "", 1, 0, 20, 18, 12, UI.white)
	local people: TextLabel? = nil
	local open = app.drawer
	if open then
		local d = r[open]
		-- Its own layer: above the wallet, the clothes on trial and the quiz picture.
		local layer = UI.box(app.root, 0, 0, app.w, app.h, nil)
		layer.Name = "Drawer"
		layer.ZIndex = 20
		table.insert(menus, layer)
		local card = UI.card(layer, d.x, d.y, d.w, d.h, UI.paper, 18)
		card.Active = true
		local edge = (if open == "more" then more else quiz):FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Thickness = 4
		end
		local function tile(index: number, caption: string, color: Color3, action: () -> (), mark: string?): TextButton
			return UI.button(card, caption, 7 + (index - 1) * (d.tile + r.gap), 8, d.tile, r.size, color, action, mark)
		end
		if open == "more" then
			tile(1, T("전당"), UI.mint, go("hall"), "crown")
			tile(2, T("내 작품"), UI.white, go("works"), "works")
			tile(3, T("설정"), UI.white, go("settings"), "settings")
		else
			local function choice(index: number, name: string, hint: string, color: Color3, action: () -> ()): TextLabel
				local button = tile(index, "", color, action)
				button.Name = name
				local middle = math.floor((r.size - 5) / 2)
				UI.text(button, name, 5, middle - 18, d.tile - 10, 20, 16).Name = "Title"
				return UI.text(button, hint, 5, middle + 1, d.tile - 10, 17, 13, UI.ink2)
			end
			people = choice(1, T("다 같이 퀴즈"), "", UI.lilac, function()
				app.drawer = nil
				app.send("QuizPlaza", "visit")
				app.render()
			end)
			choice(2, T("혼자 퀴즈"), Config.Quiz.Count .. T("문제 이어 풀기"), UI.white, function()
				if not app.profile or not app.profile.playOpen then
					app.toast(T("프로필과 플레이 상태를 확인해 주세요."))
					return
				end
				go("quiz")()
			end)
		end
	end
	local checked, shown = -1, -1
	return menus,
		function()
			if os.clock() - checked < 0.3 then
				return
			end
			checked = os.clock()
			local n = QuizBoard.guests()
			if n == shown then
				return
			end
			shown = n
			badge.Visible = n > 0
			number.Text = tostring(n)
			if people then
				people.Text = if n > 0 then n .. T("명이 풀고 있어요") else T("눌러서 바로 앉기")
			end
		end
end

local function lobbyHud(app: any): any
	local r = LobbyLayout.compute(app.w, app.h, app.free, Input.TouchEnabled)
	local menus, count = topMenu(app, r)
	if app.profile then
		local purse = UI.box(app.root, r.moneyX, r.moneyY, r.wallet, 36, UI.ink, 18)
		purse.Name = "Wallet"
		table.insert(menus, purse)
		UI.outline(purse, 1.5, UI.white)
		-- The longer number gets more of the pill, and both get smaller before one is cut off.
		local values = { tostring(app.profile.coins), tostring(app.profile.stats.likes or 0) }
		local room, digits = r.wallet - 66, math.max(2, #values[1] + #values[2])
		local x = 5
		for i, value in ipairs(values) do
			local badge = UI.box(purse, x, 6, 24, 24, if i == 1 then UI.gold else UI.coral, 12)
			UI.mark(badge, if i == 1 then "star" else "thumb", 5, 5, 14)
			local span = math.floor(room * #value / digits)
			UI.text(purse, value, x + 26, 0, span, 36, math.clamp(math.floor(room / digits / 0.66), 9, 16), UI.white)
			x += span + 31
		end
	end
	local trial = trialBanner(app) or borrowBanner(app)
	local two = startButton(app, r.start[1], 2)
	local four = startButton(app, r.start[2], 4)
	if app.state.cancelled and not app.cancelShown then
		app.cancelShown = true
		app.toast(T("매칭이 취소됐어요. 인원을 골라 다시 시작해요."))
	end
	local quiz = QuizBoard.strip(app, r, if trial and app.w < 570 then 64 else 0, menus)
	local exhibit = Exhibit.strip(app, r.queue)
	local function tick()
		-- On the quiz floor and in front of a picture a strip takes the place of the start buttons.
		local playing, looking = quiz(), exhibit()
		local busy = playing or looking
		two(app.two, not busy)
		four(app.four, not busy)
		count()
		if trial then
			trial()
		end
	end
	tick()
	-- A tap on the plaza puts an open drawer away. Taps on buttons arrive as processed.
	local outside = Input.InputBegan:Connect(function(input, processed)
		local kind = input.UserInputType
		local tap = kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
		if app.drawer and tap and not processed then
			app.drawer = nil
			app.render()
		end
	end)
	return {
		tick = tick,
		cleanup = function()
			outside:Disconnect()
		end,
	}
end

local function queueHud(app: any): any
	local mode = app.state.mode
	app.cancelShown = false
	app.drawer = nil
	-- Only the automatic first round explains the game. A newcomer who looks around and then presses start
	-- sees the usual card.
	local whole = app.state.first and app.welcome
	-- One thin strip at the bottom, so the avatar, the floor art and the portals stay in view during the wait.
	local layout = LobbyLayout.compute(app.w, app.h, app.free, Input.TouchEnabled)
	local r = if whole then layout.welcome else layout.queue
	local width = r.w
	local card = UI.card(app.root, r.x, r.y, width, r.h, UI.paper, 16)
	card.Name = "Queue"
	local leaveW, otherW = if whole then 106 else 76, if whole then 0 else 98
	local room = width - 12 - 6 - leaveW - 4 - (if whole then 0 else otherW + 4)
	local status = UI.text(card, "", 12, 6, room, 22, 15, nil, true)
	local tip = UI.text(card, "", 12, 27, room, 18, 12, nil, true)
	-- The card opens under the finger that pressed start, so a double tap must not cancel or switch.
	local function ready(): boolean
		return workspace:GetServerTimeNow() - app.state.since > 0.7
	end
	local leave = if whole then T("먼저 구경할래요") else T("대기 취소")
	UI.button(card, leave, 12 + room + 6, 4, leaveW, 44, UI.white, function()
		if ready() then
			app.welcome = false
			app.leftAt = os.clock()
			app.send("QueueLeave")
		end
	end)
	local other = if mode == 2 then 4 else 2
	if not whole then
		UI.button(card, other .. T("인으로 변경"), width - otherW - 4, 4, otherW, 44, UI.gold, function()
			if ready() then
				app.switchTo = other
				app.send("QueueLeave")
			end
		end)
	end
	local shown = 1
	local function tick()
		local stamp = workspace:GetServerTimeNow()
		local left = math.max(0, math.ceil(app.state.due - stamp))
		local current = math.clamp(if mode == 2 then app.two else app.four, 1, mode)
		status.Text = if whole
			then T("반쪽만 그려요! 나머지는 짝이 그려요")
			else string.format(T("%d인 친구 찾는 중 %d/%d"), mode, current, mode)
		tip.Text = if left <= 0
			then T("지금 시작할게요!")
			elseif whole then left .. T("초 뒤 시작해요. 빈자리는 봇이 채워요.")
			else left .. T("초 뒤 시작, 빈자리는 봇")
		if current > shown then
			Sound.play("pop")
		end
		shown = current
	end
	tick()
	return { tick = tick }
end

function Lobby.mount(app: any): any
	return if app.state.state == "Queued" then queueHud(app) else lobbyHud(app)
end

local tips = {
	T("가장자리 눈금에 맞춰 선을 끝내면 옆 그림과 잘 이어져요."),
	T("가운데 빨간 눈금이 그림의 한가운데예요."),
	T("큰 모양부터 그리고 채우기로 색을 넣으면 빨라요."),
	T("짝도 같은 주제를 그려요. 크기를 크게 잡아 보세요."),
	T("휴지통을 누르면 선택한 레이어만 지울 수 있어요."),
	T("도형은 끌어서 크기를 정하고 손을 떼면 완성돼요."),
	T("색상환에서 원하는 색을 골라요. 옆 막대로 밝기도 바꿔 보세요."),
	T("레이어를 나눠 그리면 밑그림을 남겨 두고 색칠할 수 있어요."),
}

function Lobby.intermission(app: any): any
	local w, h = app.w, app.h
	local packet = app.state
	local preparing = packet.state == "Preparing"
	local tint = if packet.mode == 2 then UI.coral else UI.mint
	UI.backdrop(app, tint)
	local frame = UI.box(app.root, 0, 0, w, h, nil)
	local width = math.min(w - 36, 500)
	local height = math.min(290, h - 30)
	local top = (h - height) / 2
	local note = UI.card(frame, (w - width) / 2, top, width, height, UI.paper, 26)
	local tape = UI.box(note, width / 2 - 52, -13, 104, 27, UI.gold, 3)
	tape.Rotation = -2
	tape.BackgroundTransparency = 0.1
	local caption = if preparing then T("이번에 그릴 주제") else T("그림을 합치고 있어요")
	-- The time tag needs the right end of this row, so the caption moves left on narrow screens too.
	local captionW = if preparing then width - 156 else width - 20
	UI.text(note, caption, if preparing then 18 else 10, 20, captionW, 28, 18, UI.muted, preparing)
	if preparing then
		-- The time changes with the theme, so say it before the round starts.
		local level = TopicRules.level(packet.topicId)
		local tag = UI.box(note, width - 132, 19, 116, 30, if level == "hard" then UI.coral else UI.mint, 15)
		local time = T(TopicRules.labels[level]) .. " · " .. TopicRules.seconds(packet.topicId) .. T("초")
		UI.text(tag, time, 6, 0, 104, 30, 17, UI.ink)
	end
	local topicH = height - 168
	local topic = UI.wrap(UI.text(note, Topics[packet.topicId], 16, 48, width - 32, topicH, 68), 68)
	local goal = Challenge.goals[packet.challenge]
	local mission = UI.box(note, 14, height - 130, width - 28, 28, UI.ink, 14)
	UI.text(mission, T(goal.title) .. "  ·  " .. T(goal.hint), 6, 0, width - 40, 28, 15, UI.gold)
	topic.AutoLocalize = false
	local label = require(Shared.CanvasMath).region(packet.mode, packet.region).label
	local rowY = height - 88
	UI.box(note, 18, rowY - 8, width - 36, 2, UI.faint)
	UI.minimap(note, 22, rowY + 6, 66, packet.mode, packet.region, packet.bots or packet.filled)
	local where = if preparing then T("나는 ") .. T(label) else T("잠시만요!")
	UI.text(note, where, 100, rowY + 6, width - 200, 38, 25, UI.red)
	UI.text(
		note,
		if packet.bots then T("봇과 연습") else T("도전 성공 +") .. Config.ChallengeBonus .. T("코인"),
		100,
		rowY + 42,
		width - 200,
		24,
		15,
		UI.muted
	).Visible =
		preparing
	local badge = UI.box(note, width - 55, rowY + 39, 66, 66, UI.ink, 33)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Visible = preparing
	local number = UI.text(badge, "", 5, 4, 56, 56, 42, UI.gold)
	if preparing and top >= 54 then
		local tip = tips[(packet.topicId + packet.region) % #tips + 1]
		UI.text(frame, tip, 12, top + height + 12, w - 24, 32, 17, UI.ink)
	end
	if preparing and not app.settings.reduce then
		topic.AnchorPoint = Vector2.new(0.5, 0.5)
		topic.Position += UDim2.fromOffset(topic.Size.X.Offset / 2, topic.Size.Y.Offset / 2)
		Effects.pop(topic, 0.7)
	end
	local shown = -1
	local function tick()
		local _, seconds = UI.time(packet.deadline)
		if preparing and seconds ~= shown then
			shown = seconds
			number.Text = if seconds > 0 then tostring(seconds) else "!"
			Sound.play(if seconds > 0 then "count" else "go")
			if not app.settings.reduce then
				Effects.pop(badge, 1.35)
			end
		end
	end
	tick()
	return { tick = tick }
end

return Lobby
