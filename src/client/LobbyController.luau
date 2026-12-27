--!strict
local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Topics = require(Shared.Topics)
local Lobby = {}

local function logo(parent: Frame, w: number, h: number)
	local width = math.min(380, w - 34)
	local height = math.clamp(h * 0.105, 49, 76)
	local panel = UI.card(parent, (w - width) / 2, 72, width, height, UI.paper, 15)
	panel.Rotation = -2
	local box = height * 1.02
	UI.mark(panel, "cat", 6, height / 8, box)
	UI.text(panel, "HALF", box + 8, 2, (width - box) * 0.415, height - 4, 44).Font = Enum.Font.GothamBlack
	local split = box + (width - box) * 0.46
	for i = 0, 4 do
		UI.box(panel, split, height * (i + 0.12) / 5, 2, height * 0.104, UI.muted)
	end
	UI.text(panel, "DRAW", split + 6, 2, width - split - 13, height - 4, 44, UI.red).Font = Enum.Font.GothamBlack
	local tape = UI.box(panel, width - 52, -7, 43, 14, UI.gold)
	tape.Rotation = 9
end

local function matchCard(app: any, mode: number, x: number, y: number, w: number, height: number): TextLabel
	local color = if mode == 2 then UI.coral else UI.mint
	UI.box(app.root, x + 2, y + 5, w, height, UI.ink, 14)
	local button = UI.button(app.root, "", x, y, w, height, color, function()
		if app.profile and app.profile.playOpen then
			app.send("QueueJoin", mode)
		else
			app.toast(
				if app.profile
					then "공개 전 안전 설정을 확인해 주세요."
					else "프로필을 연결하고 있어요."
			)
		end
	end)
	local iconW = if w > 182 then 46 else 30
	local tile = UI.box(button, 12, (height - iconW) / 2, iconW, iconW, UI.ink, 6)
	for i = 0, mode - 1 do
		local unit = (iconW - 6) / 2
		local th = if mode == 2 then iconW - 4 else unit
		UI.box(
			tile,
			2 + i % 2 * (unit + 2),
			2 + math.floor(i / 2) * (unit + 2),
			unit,
			th,
			if i == 0 then UI.gold else UI.white,
			3
		)
	end
	local tx = iconW + 20
	UI.text(button, tostring(mode) .. "인 플레이", tx, 7, w - tx - 10, height * 0.45, 24, nil, true).Font =
		Enum.Font.GothamBlack
	return UI.text(button, "", tx, height * 0.53, w - tx - 10, height * 0.34, 15, UI.ink2, true)
end

function Lobby.mount(app: any): any
	local w, h = app.w, app.h
	local queued = app.state.state == "Queued"
	if not queued then
		local compact = w < 430
		local side = if compact then 96 else 120
		UI.button(app.root, "내 작품", 9, 7, side, 46, UI.paper, function()
			app.open("works")
		end, "works")
		UI.button(app.root, "상점", w - side - 63, 7, side, 46, UI.gold, function()
			app.open("shop")
		end, "shop")
		UI.button(app.root, "", w - 54, 7, 44, 46, UI.paper, function()
			app.open("settings")
		end, "settings")
		if app.profile and w >= 398 then
			local badge = UI.box(app.root, 18 + side, 11, 81, 38, UI.ink, 19)
			UI.mark(badge, "star", 9, 10, 17, UI.gold)
			UI.text(badge, tostring(app.profile.coins), 31, 0, 43, 38, 16, UI.paper)
		end
		if h >= 440 then
			logo(app.root, w, h)
		elseif w >= 640 then
			local flag = UI.card(app.root, (w - 176) / 2, 9, 176, 40, UI.paper)
			UI.text(flag, "HALF DRAW", 2, 0, 172, 40, 22).Font = Enum.Font.GothamBlack
		end
		local cardW = math.min(246, (w - 37) / 2)
		local height = if h < 355 then 61 else 78
		local y = h - height - 14
		local two = matchCard(app, 2, w / 2 - 7 - cardW, y, cardW, height)
		local four = matchCard(app, 4, w / 2 + 7, y, cardW, height)
		if app.state.cancelled and app.state.mode then
			local mode = app.state.mode
			UI.button(
				app.root,
				"매칭 취소됨  ·  " .. tostring(mode) .. "인 다시 대기",
				(w - 258) / 2,
				y - 56,
				258,
				44,
				UI.paper,
				function()
					app.send("QueueJoin", mode)
				end,
				"redo"
			)
		end
		local function tick()
			two.Text = string.format("%d/2 대기   ·   35초", app.two)
			four.Text = string.format("%d/4 대기   ·   45초", app.four)
		end
		tick()
		return { tick = tick }
	end
	local mode = app.state.mode
	local width = math.min(404, w - 22)
	local card = UI.card(app.root, (w - width) / 2, h - 174, width, 155, UI.paper)
	UI.mark(card, "cat", 10, 11, 60)
	local status = UI.text(card, "", 78, 8, width - 90, 35, 21, nil, true)
	local tip = UI.text(card, "", 14, 58, width - 28, 30, 15, UI.muted)
	UI.button(card, "대기 취소", 14, 98, width / 2 - 20, 44, UI.white, function()
		app.send("QueueLeave")
	end)
	local other = if mode == 2 then 4 else 2
	local suggest = UI.button(card, other .. "인 선택", width / 2 + 5, 98, width / 2 - 19, 44, UI.gold, function()
		app.switchTo = other
		app.send("QueueLeave")
	end)
	local function tick()
		local waitFor = math.max(0, math.floor(workspace:GetServerTimeNow() - app.state.since))
		local current = if mode == 2 then app.two else app.four
		status.Text = string.format("%d인  ·  %d/%d 대기 중", mode, current, mode)
		suggest.Visible = waitFor >= Config.SuggestAfter
		tip.Text = if suggest.Visible
			then "다른 인원으로 매칭해 볼까요?"
			else "함께 그릴 사람을 찾고 있어요  ·  " .. waitFor .. "초"
	end
	tick()
	return { tick = tick }
end

function Lobby.intermission(app: any): any
	local w, h = app.w, app.h
	local frame = UI.box(app.root, 0, 0, w, h, UI.ink)
	local packet = app.state
	local width = math.min(w - 38, 430)
	local height = math.min(254, h - 26)
	local note = UI.card(frame, (w - width) / 2, (h - height) / 2, width, height, UI.paper)
	local preparing = packet.state == "Preparing"
	UI.text(
		note,
		if preparing then "이번에 그릴 주제" else "그림을 합치고 있어요",
		10,
		12,
		width - 20,
		35,
		18,
		UI.muted
	)
	UI.text(note, Topics[packet.topicId], 12, 48, width - 24, height - 134, 44)
	local label = require(Shared.CanvasMath).region(packet.mode, packet.region).label
	local timer = UI.text(note, label, 10, height - 79, width - 20, 56, 24, UI.red)
	local function tick()
		local _, seconds = UI.time(packet.deadline)
		timer.Text = if preparing then label .. "  ·  " .. seconds else "잠시만요!"
	end
	tick()
	return { tick = tick }
end

return Lobby
