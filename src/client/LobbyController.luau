--!strict
local UI = require(script.Parent.UI)
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Topics = require(Shared.Topics)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local Mission = require(script.Parent.MissionController)
local Missions = require(Shared.Missions)
local Lobby = {}
-- Below this height the menu moves from the bottom to the top.
Lobby.low = 480

local function play(app: any, event: string, mode: number)
	if app.profile and app.profile.playOpen then
		app.send(event, mode)
	else
		app.toast(
			if app.profile
				then "공개 전 안전 설정을 확인해 주세요."
				else "프로필을 연결하고 있어요."
		)
	end
end

-- The preview sheet shows the cat with the unknown regions covered.
local function sheet(parent: Instance, mode: number, x: number, y: number, size: number)
	local page = UI.box(parent, x, y, size, size, UI.white, 8)
	UI.outline(page, 2.5)
	UI.mark(page, "cat", size * 0.06, size * 0.17, size * 0.88)
	local rows = if mode == 2 then 1 else 2
	for i = 1, mode - 1 do
		local cell = UI.box(
			page,
			(i % 2) * size / 2,
			math.floor(i / 2) * size / 2,
			size / 2,
			size / rows,
			if i % 2 == 1 then UI.gold else UI.sky,
			5
		)
		UI.text(cell, "?", 0, 0, size / 2, size / rows, math.floor(size * 0.36))
	end
end

local function modeCard(app: any, mode: number, x: number, y: number, w: number, mainH: number, botH: number): TextLabel
	UI.outline(UI.box(app.root, x, y + 3, w, mainH + botH + 8, UI.paper, 22), 2.5)
	local color = if mode == 2 then UI.coral else UI.mint
	local main = UI.button(app.root, "", x, y, w, mainH, color, function()
		play(app, "QueueJoin", mode)
	end)
	main.Name = mode .. "인 플레이"
	local art = mainH - 24
	sheet(main, mode, 12, 9, art)
	local left = art + 24
	local title = UI.text(
		main,
		mode .. "인 플레이",
		left,
		if mainH < 80 then 4 else 10,
		w - left - 10,
		if mainH < 80 then 26 else 32,
		25,
		nil,
		true
	)
	title.Name = "Title"
	local pill = UI.box(main, left, mainH - (if mainH < 80 then 36 else 38), w - left - 12, 25, UI.ink, 13)
	local status = UI.text(pill, "", 8, 0, w - left - 28, 25, 14, UI.white)
	UI.button(app.root, "봇이랑 하기", x + 7, y + mainH + 4, w - 14, botH, UI.lilac, function()
		play(app, "BotJoin", mode)
	end, "bot")
	return status
end

-- Counts down while a borrowed item is worn, then offers the shop.
local function trialBanner(app: any): (() -> ())?
	local trial = app.trial
	local item = trial and Catalog.byId[trial.id]
	if not trial or not item then
		return nil
	end
	local narrow, compact = app.w < 640, app.h < Lobby.low
	local width = if narrow then math.min(300, app.w - 108) else 400
	local x = if narrow then app.w - width - 14 else (app.w - width) / 2
	local y = if narrow then 106 else 12
	if compact and not narrow then
		-- Between the menu and the counters, or under the counters when that gap is too small.
		local gap = app.w - 236 - 10 - 296
		width = if gap >= 280 then math.min(360, gap) else 300
		x = if gap >= 280 then 296 else app.w - width - 14
		y = if gap >= 280 then 6 else 60
	end
	local card = UI.card(app.root, x, y, width, 58, UI.paper, 18)
	card.Name = "Trial"
	local icon = UI.box(card, 8, 8, 42, 42, Color3.fromHex(item.tint), 12)
	UI.mark(icon, Stage.marks[item.kind], 9, 9, 24)
	local line = UI.text(card, "", 58, 7, width - 146, 24, 16, nil, true)
	local small = UI.text(card, "", 58, 30, width - 146, 20, 14, UI.muted, true)
	UI.button(card, "상점", width - 80, 8, 70, 42, UI.gold, function()
		app.trial = if trial.ends > 0 then trial else nil
		app.open("shop", item.id)
	end)
	return function()
		if trial.ends > 0 then
			local left = math.max(0, math.ceil(trial.ends - workspace:GetServerTimeNow()))
			line.Text = item.label
			small.Text = "입어보는 중 · " .. left .. "초"
		else
			line.Text = "마음에 들었나요?"
			small.Text = item.label
			if os.clock() > trial.till then
				app.trial = nil
				app.render()
			end
		end
	end
end

-- A menu entry without a box: a round paper sticker and a coloured caption, sitting on the lawn.
local function entry(parent: Instance, item: { any }, x: number, y: number, w: number, h: number, action: () -> ())
	local b = UI.button(parent, "", x, y, w, h, UI.white, action)
	b.Name = item[1]
	b.BackgroundTransparency = 1
	for _, class in ipairs({ "UIStroke", "UIGradient" }) do
		local extra = b:FindFirstChildOfClass(class)
		if extra then
			extra:Destroy()
		end
	end
	local size = h - 22
	local tint = Color3.fromHex(item[4])
	local disc = UI.box(b, (w - size) / 2, 1, size, size, UI.paper, size / 2)
	UI.outline(disc, 2.5, tint)
	UI.mark(disc, item[3], size * 0.24, size * 0.24, size * 0.52, tint)
	UI.sticker(UI.text(b, item[1], 0, h - 21, w, 21, 15, tint), 2.5, UI.white)
	if item[5] then
		UI.dot(b, (w + size) / 2 - 12, 0)
	end
end

local function menu(app: any, compact: boolean): number
	local w, h = app.w, app.h
	local waiting = app.profile and Missions.waiting(app.profile.missions) > 0
	local items = {
		{ "내 작품", "works", "works", "B0567A" },
		{ "미션", "missions", "done", "B2650F", waiting },
		{ "상점", "shop", "shop", "7A55B8" },
		{ "설정", "settings", "settings", "3F7396" },
	}
	local tall = if compact then 58 else 66
	local wide = if compact then 276 else math.min(520, w)
	local lawn: Frame
	if compact then
		lawn = UI.box(app.root, 10, 5, wide, tall + 4, UI.grass, 20)
		UI.outline(lawn, 2.5, UI.leaf)
	else
		-- The lawn runs past the safe area, down to the edge of the screen.
		lawn = UI.box(app.root, (w - wide) / 2, h - tall - 4, wide, tall + 150, UI.grass, if w > 520 then 24 else 0)
		UI.outline(lawn, 2.5, UI.leaf)
		for i, spot in ipairs({ 0.02, 0.245, 0.5, 0.735, 0.955 }) do
			UI.flower(lawn, wide * spot, if i % 2 == 0 then 6 else 46, 12, if i == 3 then UI.gold else nil)
		end
	end
	lawn.Name = "Menu"
	local pitch = (wide - 12) / #items
	for i, item in ipairs(items) do
		entry(lawn, item, 6 + (i - 1) * pitch, 4, pitch, tall - 2, function()
			app.open(item[2])
		end)
	end
	return if compact then 0 else tall + 4
end

-- A small wooden price tag with one number.
local function plate(app: any, x: number, y: number, w: number, mark: string, tint: Color3, value: number): Frame
	local board = UI.box(app.root, x, y, w, 36, UI.warm, 9)
	UI.outline(board, 2.5)
	local disc = UI.box(board, 6, 4, 28, 28, tint, 14)
	UI.outline(disc, 1.5)
	UI.mark(disc, mark, 6, 6, 16, UI.ink)
	UI.text(board, tostring(value), 38, 0, w - 46, 36, 18)
	return board
end

local function lobbyHud(app: any): any
	local w, h = app.w, app.h
	local compact = h < Lobby.low
	local dock = menu(app, compact)
	if app.profile then
		plate(app, w - 122, 10, 108, "star", UI.gold, app.profile.coins).Name = "Coins"
		-- Recommendations received so far. They are never for sale.
		local likes = app.profile.stats.likes or 0
		local x, y = if compact then w - 236 else w - 122, if compact then 10 else 54
		plate(app, x, y, if compact then 104 else 108, "thumb", Color3.fromHex("FFC2D3"), likes).Name = "Likes"
	end
	local trial = trialBanner(app)
	local cardW = math.floor(math.min(262, (w - 34) / 2))
	local mainH = if compact then 70 else 88
	local botH = if compact then 40 else 46
	local y = h - dock - mainH - botH - 22
	local two = modeCard(app, 2, w / 2 - 6 - cardW, y, cardW, mainH, botH)
	local four = modeCard(app, 4, w / 2 + 6, y, cardW, mainH, botH)
	local stripW = math.min(cardW * 2 + 12, 400)
	local shown = if compact
		then Mission.strip(app, 10, 74, 276)
		else Mission.strip(app, (w - stripW) / 2, y - 54, stripW)
	if app.state.cancelled and app.state.mode then
		local mode = app.state.mode
		UI.button(
			app.root,
			"매칭 취소됨 · " .. mode .. "인 다시 대기",
			w / 2 - 145,
			y - (if shown and not compact then 108 else 58),
			290,
			46,
			UI.paper,
			function()
				app.send("QueueJoin", mode)
			end,
			"redo"
		)
	end
	local function tick()
		local short = cardW < 220
		two.Text = string.format(if short then "%d/2 대기" else "%d/2 대기 · 35초", app.two)
		four.Text = string.format(if short then "%d/4 대기" else "%d/4 대기 · 45초", app.four)
		if trial then
			trial()
		end
	end
	tick()
	return { tick = tick }
end

local function queueHud(app: any): any
	local w, h = app.w, app.h
	local mode = app.state.mode
	local compact = h < 380
	local width = math.min(440, w - 24)
	local height = if compact then 156 else 204
	local card = UI.card(app.root, (w - width) / 2, h - height - 18, width, height, UI.paper, 22)
	local status = UI.text(card, "", 18, 8, width - 110, 34, 22, nil, true)
	local clock = UI.text(card, "", width - 86, 8, 68, 34, 18, UI.muted)
	-- One seat per player. Filled seats pop in as people join.
	local seatSize = if compact then 42 else 60
	local gap = 14
	local seatX = (width - mode * seatSize - (mode - 1) * gap) / 2
	local seats: { [number]: TextLabel } = {}
	for i = 1, mode do
		local seat = UI.box(card, seatX + (i - 1) * (seatSize + gap), 48, seatSize, seatSize, UI.warm, 16)
		UI.outline(seat, 2.5)
		if i == 1 then
			seat.BackgroundColor3 = UI.gold
			UI.portrait(seat, Players.LocalPlayer.UserId, 5, 5, seatSize - 10)
		else
			seats[i] = UI.text(seat, "?", 0, 0, seatSize, seatSize - 2, math.floor(seatSize * 0.5), UI.muted)
		end
	end
	local tip = UI.text(card, "", 14, height - 91, width - 28, 26, 15, UI.muted)
	tip.Visible = not compact
	local third = (width - 44) / 3
	local rowY = height - 60
	UI.button(card, "대기 취소", 14, rowY, third, 46, UI.white, function()
		app.send("QueueLeave")
	end)
	UI.button(card, "봇이랑 하기", 22 + third, rowY, third, 46, UI.lilac, function()
		play(app, "BotJoin", mode)
	end)
	local other = if mode == 2 then 4 else 2
	local suggest = UI.button(card, other .. "인으로 변경", 30 + third * 2, rowY, third, 46, UI.gold, function()
		app.switchTo = other
		app.send("QueueLeave")
	end)
	local shown = 1
	local function tick()
		local waited = math.max(0, math.floor(workspace:GetServerTimeNow() - app.state.since))
		local current = math.clamp(if mode == 2 then app.two else app.four, 1, mode)
		status.Text = mode .. "인 친구 찾는 중" .. string.rep(".", waited % 3 + 1)
		clock.Text = string.format("%d:%02d", math.floor(waited / 60), waited % 60)
		suggest.Visible = waited >= Config.SuggestAfter
		tip.Text = if suggest.Visible
			then "다른 인원이나 봇과 바로 시작할 수도 있어요."
			else "같이 그릴 사람을 기다리고 있어요."
		if current ~= shown then
			for i, label in pairs(seats) do
				local on = i <= current
				local seat = label.Parent :: Frame
				seat.BackgroundColor3 = if on then UI.mint else UI.warm
				label.Text = if on then "!" else "?"
				label.TextColor3 = if on then UI.ink else UI.muted
			end
			if current > shown then
				Sound.play("pop")
			end
			shown = current
		end
	end
	tick()
	return { tick = tick }
end

function Lobby.mount(app: any): any
	return if app.state.state == "Queued" then queueHud(app) else lobbyHud(app)
end

local tips = {
	"가장자리 눈금에 맞춰 선을 끝내면 옆 그림과 잘 이어져요.",
	"가운데 빨간 눈금이 그림의 한가운데예요.",
	"큰 모양부터 그리고 채우기로 색을 넣으면 빨라요.",
	"짝도 같은 주제를 그려요. 크기를 크게 잡아 보세요.",
	"지우개를 두 번 누르면 전체를 지울 수 있어요.",
}

function Lobby.intermission(app: any): any
	local w, h = app.w, app.h
	local packet = app.state
	local preparing = packet.state == "Preparing"
	local tint = if packet.mode == 2 then UI.coral else UI.mint
	UI.backdrop(app, tint:Lerp(UI.white, 0.3))
	local frame = UI.box(app.root, 0, 0, w, h, nil)
	local width = math.min(w - 36, 500)
	local height = math.min(290, h - 30)
	local top = (h - height) / 2
	local note = UI.card(frame, (w - width) / 2, top, width, height, UI.paper, 26)
	local tape = UI.box(note, width / 2 - 52, -13, 104, 27, UI.gold, 3)
	tape.Rotation = -2
	tape.BackgroundTransparency = 0.1
	local caption = if preparing then "이번에 그릴 주제" else "그림을 합치고 있어요"
	UI.text(note, caption, 10, 20, width - 20, 28, 18, UI.muted)
	local topicH = height - 146
	local topic = UI.text(note, Topics[packet.topicId], 16, 48, width - 32, topicH, 68)
	local label = require(Shared.CanvasMath).region(packet.mode, packet.region).label
	local rowY = height - 88
	UI.box(note, 18, rowY - 8, width - 36, 2, UI.faint)
	UI.minimap(note, 22, rowY + 6, 66, packet.mode, packet.region, packet.bots)
	local where = if preparing then "나는 " .. label else "잠시만요!"
	UI.text(note, where, 100, rowY + 6, width - 200, 38, 25, UI.red)
	UI.text(note, "이 부분만 그려요", 100, rowY + 42, width - 200, 24, 15, UI.muted).Visible = preparing
	local badge = UI.box(note, width - 55, rowY + 39, 66, 66, UI.ink, 33)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Visible = preparing
	local number = UI.text(badge, "", 5, 4, 56, 56, 42, UI.gold)
	if preparing and top >= 54 then
		local tip = tips[(packet.topicId + packet.region) % #tips + 1]
		local line = UI.box(frame, (w - width) / 2, top + height + 16, width, 34, UI.paper, 17)
		UI.text(line, tip, 14, 0, width - 28, 34, 16)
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
