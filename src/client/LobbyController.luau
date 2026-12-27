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
local Lobby = {}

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
	UI.box(app.root, x, y + 4, w, mainH + botH + 9, UI.ink, 20)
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
	UI.button(app.root, "봇이랑 하기", x + 5, y + mainH + 4, w - 10, botH, UI.lilac, function()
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
	local narrow, compact = app.w < 640, app.h < 380
	local width = if narrow then math.min(300, app.w - 108) else 400
	local x = if narrow then app.w - width - 14 else (app.w - width) / 2
	local y = if narrow then 106 else 12
	if compact and not narrow then
		-- Between the menu buttons and the counters.
		x = 218
		width = math.min(360, app.w - 236 - 10 - x)
		y = 6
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

local function lobbyHud(app: any): any
	local w, h = app.w, app.h
	local compact = h < 380
	local size = if compact then 58 else 70
	for i, item in
		ipairs({
			{ "내 작품", "works", UI.paper, "works" },
			{ "상점", "shop", UI.gold, "shop" },
			{ "설정", "settings", UI.paper, "settings" },
		} :: { { any } })
	do
		local x = if compact then 12 + (i - 1) * (size + 8) else 14
		local y = if compact then 6 else 10 + (i - 1) * (size + 10)
		UI.box(app.root, x, y + 4, size, size, UI.ink, 17)
		UI.button(app.root, item[1], x, y, size, size, item[3], function()
			app.open(item[2])
		end, item[4])
	end
	if app.profile then
		local purse = UI.box(app.root, w - 128, 10, 114, 42, UI.ink, 21)
		local coin = UI.box(purse, 5, 5, 32, 32, UI.gold, 16)
		UI.mark(coin, "star", 7, 7, 18, UI.ink)
		UI.text(purse, tostring(app.profile.coins), 42, 0, 62, 42, 19, UI.white)
		-- Recommendations received so far. They are never for sale.
		local likes = UI.box(
			app.root,
			if compact then w - 236 else w - 128,
			if compact then 10 else 58,
			if compact then 100 else 114,
			if compact then 42 else 38,
			UI.ink,
			19
		)
		likes.Name = "Likes"
		local tall = likes.Size.Y.Offset
		local dot = UI.box(likes, 5, 5, tall - 10, tall - 10, UI.coral, tall / 2 - 5)
		UI.mark(dot, "thumb", (tall - 28) / 2, (tall - 28) / 2, 18, UI.white)
		local count = tostring(app.profile.stats.likes or 0)
		UI.text(likes, count, tall, 0, likes.Size.X.Offset - tall - 10, tall, 18, UI.white)
	end
	local trial = trialBanner(app)
	local cardW = math.floor(math.min(262, (w - 34) / 2))
	local mainH = if compact then 70 else 88
	local botH = if compact then 40 else 46
	local y = h - mainH - botH - 24
	local two = modeCard(app, 2, w / 2 - 6 - cardW, y, cardW, mainH, botH)
	local four = modeCard(app, 4, w / 2 + 6, y, cardW, mainH, botH)
	if app.state.cancelled and app.state.mode then
		local mode = app.state.mode
		UI.button(
			app.root,
			"매칭 취소됨 · " .. mode .. "인 다시 대기",
			w / 2 - 145,
			y - 58,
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
	UI.backdrop(app, tint)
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
