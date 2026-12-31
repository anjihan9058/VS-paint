--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(Shared.Topics)
local Config = require(Shared.Config)
local Layout = require(Shared.QuizLayout)
local Renderer = require(script.Parent.CanvasRenderer)
local Effects = require(script.Parent.Effects)
local UI = require(script.Parent.UI)
local Sound = require(script.Parent.Sound)
local Q = Config.Quiz
local Quiz = {}
local names = { people = "플레이어 작품", mixed = "플레이어 + 봇", bot = "봇 작품" }
local colors = { UI.gold, UI.sky, UI.lilac, UI.mint }

-- Every completion packet refers to a view already held here. No second pixel transfer on answer.
local function send(app: any, action: string, key: string?, value: any?)
	if app.quizBusy then
		return
	end
	app.quizBusy = os.clock()
	app.send("Quiz", action, key, value)
end

function Quiz.enter(app: any, review: boolean)
	app.quiz = { phase = "loading" }
	app.quizBusy = nil
	send(app, if review then "inspect" else "start")
end
function Quiz.leave(app: any)
	app.quiz = nil
	app.quizBusy = nil
	app.send("Quiz", "close")
end

function Quiz.receive(app: any, packet: any)
	local previous = app.quiz
	if not previous or app.state.state ~= "Lobby" then
		return
	end
	local phase = packet.phase
	if phase ~= "error" and (app.page == "quizReview") ~= (phase == "review" or phase == "empty") then
		return
	end
	if phase == "result" or phase == "hidden" then
		if previous.token ~= packet.token and previous.phase ~= "loading" then
			return
		end
		if phase == "hidden" then
			packet = previous
			packet.pixels = nil
		else
			packet.pixels = previous.pixels
			packet.mode = previous.mode
			if previous.phase ~= "result" then
				Sound.play(if packet.answer == packet.picked then "go" else "hurry")
			end
		end
	elseif phase == "question" then
		Sound.play("slide")
	end
	app.quizBusy = nil
	app.quiz = packet
	app.render()
end

local function label(
	parent: Instance,
	s: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3?
): TextLabel
	local t = UI.text(parent, s, x, y, w, h, size, color or UI.ink)
	t.TextWrapped = true
	UI.fit(t, size)
	return t
end

local function close(app: any)
	local q = app.quiz
	if app.page == "quizReview" then
		app.open("settings")
	elseif q and q.retry then
		app.toast("보상 저장을 다시 시도하거나 광장으로 나갈 수 있어요.")
		app.confirm("저장하지 못한 보상이 있어요. 나갈까요?", app.close)
	elseif q and q.index and not q.paid and (q.index > 1 or q.phase == "result") then
		app.confirm("지금 나가면 이번 판의 코인을 받을 수 없어요. 나갈까요?", app.close)
	else
		app.close()
	end
end

local function picture(app: any, panel: Frame, r: any, q: any, review: boolean)
	local frame = UI.card(panel, r.frameX - 5, r.frameY - 5, r.pw + 10, r.ph + 10, UI.gold, 10)
	frame.Name = "QuizFrame"
	local canvas = UI.box(frame, 5, 5, r.pw, r.ph, UI.white)
	if q.pixels then
		local old = buffer.len(q.pixels) == 16384
		local image = Renderer.new(
			canvas,
			if old then 128 else 256,
			if old or q.mode == 2 then 128 else 256,
			app.settings.fallback
		)
		image.write(q.pixels)
	else
		label(canvas, "숨긴 작품", 3, 0, r.pw - 6, r.ph, 18, UI.muted)
	end
	local flag = q.source ~= "bot" and not review and q.pixels ~= nil
	local width = if r.side then 142 elseif flag then math.min(178, r.sourceW - 84) else math.min(180, r.sourceW)
	local x = if r.side
		then r.sourceRight - width - (if flag then 84 else 0)
		else 16 + math.floor((r.sourceW - width - (if flag then 84 else 0)) / 2)
	local stamp = UI.box(panel, x, r.sourceY + 5, width, 32, UI.ink, 15)
	UI.text(stamp, names[q.source] or "퀴즈 작품", 5, 0, width - 10, 32, 15, UI.white)
	if flag then
		UI.button(panel, "신고", x + width + 10, r.sourceY, 74, 42, UI.white, function()
			app.confirm("이 그림을 숨기고 다시 심사를 요청할까요?", function()
				if app.quiz ~= q or app.quizBusy then
					return
				end
				send(app, "report", q.token)
				q.pixels = nil
				app.render()
			end)
		end, "report")
	end
end

local function judge(app: any, panel: Frame, r: any, q: any)
	local x, y, w, h = r.x, r.y, r.w, r.h
	local top = y + math.floor((h - 164) / 2)
	label(
		panel,
		if q.flagged then "신고 접수 · 재심사" else "참여자 모두 동의함",
		x,
		top,
		w,
		28,
		18,
		if q.flagged then UI.red else UI.muted
	)
	label(panel, Topics[q.topic], x, top + 31, w, 47, 25)
	UI.text(panel, "주제와 내용이 적절한지 확인해 주세요", x, top + 81, w, 24, 15, UI.ink2)
	for i, caption in ipairs({ "제외", "승인" }) do
		local bw = (w - 12) / 2
		UI.button(
			panel,
			caption,
			x + (i - 1) * (bw + 12),
			top + 115,
			bw,
			48,
			if i == 1 then UI.coral else UI.mint,
			function()
				app.confirm("이 작품을 " .. caption .. "할까요?", function()
					if app.quiz == q then
						send(app, "judge", q.token, i == 2)
					end
				end)
			end
		)
	end
end

local function progress(panel: Frame, r: any, q: any)
	local side = math.min(35, math.floor((r.w - 94) / Q.Count))
	local x = r.x + math.floor((r.w - 48 - Q.Count * (side + 6) + 6) / 2)
	for i = 1, Q.Count do
		local v = q.history[i]
		local c = if v == true then UI.mint elseif v == false then UI.coral elseif i == q.index then UI.gold else UI.faint
		local slot = UI.box(panel, x + (i - 1) * (side + 6), r.y + math.floor((r.before - 18) / 2), side, 14, c, 7)
		if i == q.index then
			UI.outline(slot, 2, UI.ink)
		end
	end
end

local function result(app: any, panel: Frame, r: any, q: any)
	local x, y, w, h = r.x, r.y, r.w, r.h
	local done = q.index == Q.Count
	local right = q.picked == q.answer
	local title = if q.picked == 0
		then "시간 끝!"
		elseif right then (if q.streak > 1 then q.streak .. "연속 정답!" else "정답!")
		else "아쉬워요!"
	local top = y + math.max(0, math.floor((h - 238) / 2))
	local dense = h < 238
	local tag = UI.box(panel, x, top, w, if dense then 32 else 42, if right then UI.mint else UI.coral, 12)
	UI.text(tag, title, 5, 0, w - 10, if dense then 32 else 42, if dense then 19 else 24)
	local answer = Topics[q.choices[q.answer]]
	label(panel, answer, x, top + (if dense then 33 else 49), w, if dense then 41 else 57, if dense then 23 else 29)
	local line = if done
		then (if q.retry
			then "코인을 저장하지 못했어요"
			else q.score .. " / " .. Q.Count .. " 정답   ·   +" .. q.paid .. "코인")
		elseif right and q.today >= Q.Daily then q.score .. "개 정답  ·  연습 중"
		elseif right then q.score
			.. "개 정답   ·   "
			.. math.min(Q.Daily - q.today, q.score * Q.Coins)
			.. "코인 적립 중"
		elseif q.picked ~= 0 then "내 선택   " .. Topics[q.choices[q.picked]]
		else "다음 그림에 도전해 보세요"
	local lineY = top + (if dense then 75 else 108)
	UI.text(panel, line, x, lineY, w, if dense then 22 else 31, if dense then 16 else 21)
	local detail = if done and not q.retry
		then (if q.today >= Q.Daily
			then "오늘 보상 완료 · 계속 연습할 수 있어요"
			else "오늘 " .. q.today .. " / " .. Q.Daily .. "코인  ·  최고 " .. q.best .. "연속")
		elseif q.today >= Q.Daily then "오늘 코인을 모두 받았어요"
		else Q.Count .. "문제 완주 시 지급  ·  만점 보너스 +" .. Q.Perfect
	UI.text(panel, detail, x, lineY + (if dense then 22 else 33), w, if dense then 22 else 28, 15, UI.muted)
	local bh = if dense then 46 else 54
	local by = top + (if dense then 125 else 182)
	if done and not q.retry then
		local half = (w - 12) / 2
		UI.button(panel, "광장으로", x, by, half, bh, UI.white, app.close, "home")
		UI.button(panel, "한 판 더", x + half + 12, by, half, bh, UI.gold, function()
			if app.quizBusy then
				return
			end
			Quiz.enter(app, false)
			app.render()
		end, "redo")
	else
		UI.button(
			panel,
			if q.retry then "보상 저장 재시도" else "다음 문제",
			x,
			by,
			w,
			bh,
			UI.gold,
			function()
				send(app, if q.retry then "retry" else "next", q.token)
			end,
			"redo"
		)
	end
	if not q.shown then
		q.shown = true
		if not app.settings.reduce then
			Effects.pop(tag, 0.8)
			if right or (done and q.score > 0) then
				Effects.confetti(panel, x + w / 2, top + 40, math.min(w, 300))
			end
		end
		if done and q.paid and q.paid > 0 then
			Sound.play("win")
		end
	end
end
local function question(app: any, panel: Frame, r: any, q: any)
	progress(panel, r, q)
	local meter = UI.box(panel, r.x, r.y + r.before - 11, r.w, 5, UI.faint, 3)
	local bar = UI.box(meter, 0, 0, r.w, 5, UI.mint, 3)
	local timer = UI.text(panel, "", r.x + r.w - 45, r.y, 45, r.before - 8, 17, UI.ink)
	for i, choice in ipairs(q.choices) do
		local b = r.buttons[i]
		local option = UI.button(panel, "", b.x, b.y, b.w, b.h, UI.white, function()
			if app.quiz ~= q or app.quizBusy then
				return
			end
			q.selection = i
			send(app, "answer", q.token, i)
			app.render()
		end)
		option.Name = "QuizOption" .. i
		local d = math.min(34, math.floor(b.h * 0.57))
		if b.w < 185 then
			d = 21
		end
		local badge = UI.box(option, 7, math.floor((b.h - d) / 2), d, d, colors[i], math.ceil(d / 3))
		UI.text(badge, string.char(64 + i), 0, 0, d, d, math.min(18, d - 4))
		local text = label(option, Topics[choice], d + 13, 1, b.w - d - 19, b.h - 4, if b.w < 185 then 15 else 19)
		text.TextXAlignment = Enum.TextXAlignment.Center
		if q.selection == i then
			option.BackgroundColor3 = UI.gold
		end
	end
	local info = if q.today >= Q.Daily
		then "오늘 보상 완료 · 연습 중"
		else "정답 +" .. Q.Coins .. "코인  ·  만점 +" .. Q.Perfect .. "  ·  완주 시 지급"
	UI.text(panel, info, r.x, r.y + r.h - r.after + 2, r.w, r.after, 15, UI.muted)
	local old = -1
	return function()
		local t = q.deadline - workspace:GetServerTimeNow()
		local left = math.ceil(math.max(0, t))
		if old ~= left then
			old = left
			timer.Text = left .. "초"
			timer.TextColor3 = if left <= 4 then UI.red else UI.ink
			if not app.quizBusy and left > 0 and left <= 3 then
				Sound.play("count")
			end
		end
		bar.Size = UDim2.new(math.clamp(t / Q.Seconds, 0, 1), 0, 1, 0)
		bar.BackgroundColor3 = if left <= 4 then UI.coral else UI.mint
		if t < -0.12 and not app.quizBusy then
			send(app, "answer", q.token, 0)
		end
	end
end

function Quiz.mount(app: any): any
	local q = app.quiz
	local review = app.page == "quizReview"
	local title = if review
		then "퀴즈 심사"
		elseif q.index then "그림 퀴즈   " .. q.index .. " / " .. Q.Count
		else "그림 퀴즈"
	local panel, w, h = UI.modal(app, title, 1110, 697, function()
		close(app)
	end, UI.lilac, Layout.minimum(app.w, app.h))
	panel.Name = "QuizPanel"
	local tick
	if q.phase == "loading" or q.phase == "empty" or q.phase == "error" then
		label(panel, q.message or "그림을 고르고 있어요…", 15, h / 2 - 28, w - 30, 64, 23)
		if q.phase ~= "loading" then
			UI.button(
				panel,
				if review then "새로고침" else "다시 시작",
				w / 2 - 102,
				h / 2 + 51,
				204,
				48,
				UI.gold,
				function()
					Quiz.enter(app, review)
					app.render()
				end,
				"redo"
			)
		end
	else
		local aspect = if q.mode == 2 and q.pixels and buffer.len(q.pixels) ~= 16384 then 2 else 1
		local r = Layout.compute(w, h, aspect)
		picture(app, panel, r, q, review)
		if q.phase == "review" then
			judge(app, panel, r, q)
		elseif q.phase == "result" then
			result(app, panel, r, q)
		else
			tick = question(app, panel, r, q)
		end
	end
	return {
		tick = function()
			if app.quizBusy and os.clock() - app.quizBusy > 15 then
				app.quizBusy = nil
				if q.phase == "loading" then
					q.phase = "error"
					q.message = "문제를 불러오지 못했어요."
					app.render()
				else
					app.toast("응답이 늦어요. 한 번 더 눌러 주세요.")
				end
				return
			end
			if tick then
				tick()
			end
		end,
	}
end
return Quiz
