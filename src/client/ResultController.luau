--!strict
local T = require(script.Parent.Locale).text
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Math = require(Shared.CanvasMath)
local Topics = require(script.Parent.Locale).topics
local Config = require(Shared.Config)
local Challenge = require(Shared.Challenge)
local Flags = require(Shared.Flags)
local UI = require(script.Parent.UI)
local Renderer = require(script.Parent.CanvasRenderer)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Viewer = require(script.Parent.ArtworkViewer)
local Result = {}

-- A seat that a bot drew, alone with one player or among several people.
local function isBot(art: any, slot: number): boolean
	return art.participants[slot] == 0
		and (art.bots == true or (art.filled ~= nil and table.find(art.filled, slot) ~= nil))
end

local function name(art: any, index: number): string
	if art.labels then
		return art.labels[index]
	end
	local id = art.participants[index]
	if id == 0 then
		return if isBot(art, index) then T("봇") else T("빈 자리")
	end
	local player = Players:GetPlayerByUserId(id)
	return if player then player.DisplayName else "#" .. tostring(id)
end

local function report(app: any, art: any)
	local form = app.report
	local panel, width, height = UI.modal(app, T("신고 및 차단"), 456, 552, function()
		app.report = nil
		app.render()
	end)
	local w = width - 28
	local total = 30 + art.mode * 51 + 36 + 102 + 140
	local list = UI.scroll(panel, 10, 65, width - 20, height - 75, total)
	local targets, reasons = {}, {}
	local function selectButtons()
		for i, button in pairs(targets) do
			button.BackgroundColor3 = if i == form.slot then UI.gold else UI.white
			UI.selected(button, i == form.slot)
		end
		for i, button in ipairs(reasons) do
			button.BackgroundColor3 = if i == form.reason then UI.gold else UI.white
			UI.selected(button, i == form.reason)
		end
	end
	UI.text(list, T("어느 부분인가요?"), 5, 0, w - 8, 27, 15, UI.muted, true)
	local y = 30
	for i, id in ipairs(art.participants) do
		local text = Math.region(art.mode, i).label .. "  ·  " .. name(art, i)
		if id ~= 0 and id ~= Players.LocalPlayer.UserId then
			targets[i] = UI.button(list, text, 4, y, w - 4, 44, UI.white, function()
				form.slot = i
				selectButtons()
			end)
		else
			UI.text(list, text, 6, y, w - 8, 44, 15, UI.muted)
		end
		y += 51
	end
	UI.text(list, T("신고 사유"), 6, y, w - 8, 30, 15, UI.muted, true)
	y += 35
	for i, label in ipairs(Config.Reasons) do
		local half = w / 2
		reasons[i] = UI.button(
			list,
			T(label),
			4 + (i - 1) % 2 * half,
			y + math.floor((i - 1) / 2) * 51,
			half - 7,
			44,
			UI.white,
			function()
				form.reason = i
				selectButtons()
			end
		)
	end
	y += 111
	UI.button(list, T("신고하고 그림 숨기기"), 4, y, w - 4, 46, UI.coral, function()
		if not form.slot or not form.reason then
			app.toast(T("다른 참여자의 영역과 사유를 골라 주세요."))
			return
		end
		app.hidden[art.id] = true
		app.send("Report", art.id, form.slot, form.reason)
		app.report = nil
		app.render()
	end, "report")
	UI.button(list, T("사용자 차단 및 매칭 제외"), 4, y + 54, w - 4, 46, UI.paper, function()
		if not form.slot then
			app.toast(T("먼저 차단할 사용자를 골라 주세요."))
			return
		end
		local target = art.participants[form.slot]
		app.send("Block", art.id, target, true)
		local player = Players:GetPlayerByUserId(target)
		if player then
			pcall(function()
				StarterGui:SetCore("PromptBlockPlayer", player)
			end)
		end
	end, "lock")
	selectButtons()
end

local function renderImage(
	app: any,
	root: Frame,
	art: any,
	x: number,
	y: number,
	size: number,
	height: number,
	timer: TextLabel
)
	local color = app.tint("frame", UI.gold)
	local body = UI.card(root, x - 7, y - 7, size + 14, height + 14, color, 9)
	local inset = UI.box(body, 7, 7, size, height, UI.white)
	if app.hidden[art.id] then
		UI.text(inset, T("숨긴 작품"), 5, 0, size - 10, height, 21, UI.muted)
		return
	end
	local legacy = buffer.len(art.pixels) == 16384
	local image = Renderer.new(
		inset,
		if legacy then 128 else 256,
		if legacy or art.mode == 2 then 128 else 256,
		app.settings.fallback
	)
	local step = image.write(art.pixels)
	if step > 1 then
		app.toast(T("축소 미리보기예요. 원본은 유지돼요."))
	end
	Viewer.bind(app, root, inset, image.label, timer, size, height)
	if legacy or app.played[art.id] or art.state ~= "Reveal" then
		return
	end
	app.played[art.id] = true
	if app.settings.reduce then
		Sound.play("win")
		return
	end
	-- Hold the torn pieces apart for a beat, then slam them together.
	image.label.Visible = false
	local pieces = {}
	for slot = 1, art.mode do
		local region = Math.region(art.mode, slot)
		local px, py = size * region.x / 256, size * region.y / 256
		local pw, ph = size / 2, size / 2
		local sx = if slot % 2 == 1 then -1 else 1
		local sy = if art.mode == 2 then 0 elseif slot <= 2 then -1 else 1
		local center = Vector2.new(px + pw / 2, py + ph / 2)
		local apart = UDim2.fromOffset(center.X + sx * size * 0.1, center.Y + sy * size * 0.1)
		local piece = UI.box(inset, 0, 0, pw, ph, UI.white)
		piece.Name = "Piece"
		piece.ZIndex = 5
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromOffset(center.X + sx * size * 0.75, center.Y + sy * size * 0.4)
		piece.Rotation = sx * 16
		UI.outline(piece, 2)
		local part = Renderer.new(piece, region.w, region.h, not image.native())
		part.write(Math.crop(art.pixels, art.mode, slot))
		TweenService:Create(piece, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = apart,
			Rotation = sx * 4,
		}):Play()
		pieces[slot] = { frame = piece, goal = UDim2.fromOffset(center.X, center.Y) }
	end
	Sound.play("slide")
	task.delay(0.95, function()
		if not inset:IsDescendantOf(game) then
			return
		end
		for _, piece in ipairs(pieces) do
			TweenService:Create(piece.frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = piece.goal,
				Rotation = 0,
			}):Play()
		end
		task.wait(0.21)
		if not inset:IsDescendantOf(game) then
			return
		end
		image.label.Visible = true
		for _, piece in ipairs(pieces) do
			piece.frame:Destroy()
		end
		Sound.play("snap")
		Sound.play("win")
		local flash = UI.box(inset, 0, 0, size, height, UI.white)
		flash.ZIndex = 8
		local fade = TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
		fade.Completed:Connect(function()
			flash:Destroy()
		end)
		fade:Play()
		Effects.confetti(root, x + size / 2, y + height * 0.45, size * 0.8)
	end)
end

-- Portrait, name and region. While the result is open, other people's pieces can be recommended.
-- Returns a painter that shows the votes, or nil when this seat has none.
local function credit(
	app: any,
	parent: Instance,
	art: any,
	slot: number,
	x: number,
	y: number,
	w: number,
	h: number,
	live: boolean
): ((number, boolean, boolean) -> ())?
	local id = art.participants[slot]
	local mine = id == Players.LocalPlayer.UserId
	local chip = UI.box(parent, x, y, w, h, if mine then UI.gold else UI.warm, 12)
	local roomy = w >= 205
	local face = if roomy then h - 8 else 30
	if id ~= 0 then
		UI.portrait(chip, id, 5, (h - face) / 2, face)
	elseif isBot(art, slot) then
		UI.mark(chip, "bot", 9, (h - 22) / 2, 22, UI.muted)
	end
	local votes = live and not art.bots and id ~= 0 and (not art.eligible or art.eligible[slot])
	local left = if id ~= 0 or isBot(art, slot) then face + 11 else 10
	local side = if not votes then 0 elseif roomy then 80 else 54
	local room = w - left - side - 8
	-- Read live and never saved with the picture, so somebody who left or hid it shows no flag.
	local owner = live and id ~= 0 and Players:GetPlayerByUserId(id)
	local flag = owner and Flags.emoji(owner:GetAttribute("Flag"))
	local label = name(art, slot)
	local span = if flag then math.min(room - 25, UI.lineWidth(label, 16) + 4) else room
	UI.text(chip, label, left, 4, span, 23, 16, UI.ink, true)
	if flag then
		UI.text(chip, flag, left + span + 1, 4, 24, 23, 17).Name = "Flag"
	end
	UI.text(chip, T(Math.region(art.mode, slot).label), left, 25, room, h - 29, 13, UI.ink2, true)
	if not votes then
		return nil
	end
	local box: GuiObject = if mine
		then UI.box(chip, w - side - 3, 5, side, h - 10, UI.ink, 13)
		else UI.button(chip, "", w - side - 4, 4, side, h - 8, UI.white, function()
			if app.voted then
				app.toast(T("추천은 한 판에 한 번이에요."))
			elseif app.hidden[art.id] then
				app.toast(T("숨긴 작품은 추천할 수 없어요."))
			else
				app.send("Recommend", art.id, slot)
			end
		end)
	box.Name = "Recommend"
	local tall = box.Size.Y.Offset
	local ink = if mine then UI.gold else UI.ink
	-- A narrow chip has no room beside the thumb, where the caption was cut off. Put it underneath.
	local stacked = not roomy and not mine
	local count: TextLabel
	if stacked then
		UI.mark(box, "thumb", (side - 16) / 2, 3, 16, ink)
		count = UI.text(box, "", 3, 18, side - 6, tall - 23, 13, ink)
	else
		local fg = if mine then UI.white else UI.ink
		UI.mark(box, "thumb", 9, (tall - 18) / 2 - (if mine then 0 else 2), 18, ink)
		count = UI.text(box, "", 30, 0, side - 36, tall - (if mine then 0 else 4), 17, fg)
	end
	-- The leading piece of four wears a crown.
	local badge = UI.box(chip, -3, -7, 24, 24, UI.ink, 12)
	badge.ZIndex = 3
	badge.Visible = false
	UI.mark(badge, "crown", 5, 5, 14, UI.gold)
	return function(total: number, voted: boolean, best: boolean)
		count.Text = if voted then "✓" elseif total == 0 and not mine then T("추천") else tostring(total)
		badge.Visible = best
		if not mine then
			box.BackgroundColor3 = if voted then UI.gold else UI.white
			UI.selected(box, voted)
		end
	end
end

-- Mirrors the server rule: at least two votes and no tie, in a round of four.
local function leader(totals: { number }, mode: number): number?
	local top, slot = 1, nil
	for i = 1, mode do
		local n = totals[i] or 0
		if n > top then
			top, slot = n, i
		elseif n == top then
			slot = nil
		end
	end
	return if mode == 4 then slot else nil
end

local function shareButton(app: any, parent: Instance, art: any, x: number, y: number, width: number)
	local shared = false
	local paid = false
	for _, item in ipairs(app.profile.works) do
		if item.id == art.id then
			shared = item.shared == true
			paid = item.quizBonus ~= nil
		end
	end
	UI.button(
		parent,
		if shared
			then T("출품 취소")
			elseif paid then T("다시 출품")
			else T("퀴즈 출품 +") .. Config.Quiz.ArtistCoins,
		x,
		y,
		width,
		46,
		if shared then UI.warm else UI.lilac,
		function()
			local message = if shared
				then T("동의를 취소하고 퀴즈에서 뺄까요?")
				else T(
					"전원 동의 후 채택되면 익명으로 출제되고, 추천이 많으면 전당에 이름과 함께 걸려요. "
				) .. (if paid
					then T("이미 지급된 작품이에요.")
					else T("그린 사람마다 한 번씩 +") .. Config.Quiz.ArtistCoins .. T("코인!")) .. T(
					" 동의할까요?"
				)
			app.confirm(message, function()
				app.send("Quiz", "share", art.id, not shared)
			end)
		end,
		"quiz"
	)
end

function Result.mount(app: any): any
	local w, h = app.w, app.h
	local live = app.state.state == "Reveal"
	local art = if live then app.state else app.art
	UI.backdrop(app, if not live then UI.lilac elseif art.mode == 2 then UI.coral else UI.mint)
	local root = UI.box(app.root, 0, 0, w, h, nil)
	local wide = w >= 534 and w > h * 1.17
	local detailW = math.min(if wide then math.min(w * 0.46, 440) else w - 22, 466)
	local chipsH = if art.mode == 2 then 60 else 114
	local separate = live and wide and h < chipsH + 360
	local detailH = chipsH + (if separate then 143 elseif live then 196 else 116)
	local marginTop = if wide then 16 else 60
	local available = if wide then h - (if separate then 94 else 40) else h - marginTop - detailH - 40
	local aspect = if art.mode == 2 and buffer.len(art.pixels) ~= 16384 then 2 else 1
	local size = 2
		* math.floor(
			math.max(58, math.min(available * aspect, if wide then w - detailW - 74 else w - 44, 640 * aspect)) / 2
		)
	local height = size / aspect
	local groupX = (w - detailW - size - 46) / 2
	local sheetX = if wide then groupX else (w - size) / 2
	local sheetY = if wide
		then (h - height - (if separate then 56 else 0)) / 2
		else marginTop + math.max(0, (available - height) / 2)
	local dx = if wide then groupX + size + 46 else (w - detailW) / 2
	local dy = if wide then math.max(8, (h - detailH - 52) / 2) else sheetY + height + 26
	local label = if live then T("완성!") elseif art.review then T("신고 검토") else T("내 작품")
	local titleX = if wide then dx else 14
	local titleY = if wide then dy else 5
	local titleW = if wide then detailW else w - 28
	if wide then
		UI.card(root, dx - 16, dy - 9, detailW + 30, math.min(h - dy, detailH + 62), UI.paper, 22)
	else
		UI.box(root, -100, -100, w + 200, 150, UI.paper)
		UI.box(root, -100, 48, w + 200, 3, UI.ink)
		UI.box(root, -100, dy - 11, w + 200, h - dy + 120, UI.paper)
		UI.box(root, -100, dy - 11, w + 200, 3, UI.ink)
	end
	local topicHeading = UI.wrap(
		UI.text(root, label .. "  ·  " .. Topics[art.topicId], titleX + 4, titleY, titleW - 78, 40, 25, nil, true),
		25
	)
	topicHeading.AutoLocalize = false
	local timer = UI.text(root, "", titleX + titleW - 72, titleY, 68, 40, 20, UI.red)
	renderImage(app, root, art, sheetX, sheetY, size, height, timer)
	local baseY = if wide then dy + 42 else dy
	local footer = math.min(h - 57, baseY + detailH - 54)
	local panel = UI.scroll(root, dx - 3, baseY, detailW + 10, footer - baseY - 4, detailH - 54)
	local offset = if live then 28 else 0
	if live then
		local goal = Challenge.goals[art.challenge]
		local reward = "+" .. Config.ChallengeBonus .. T("코인")
		local message = if art.team
			then T("전원 성공!  ·  ") .. reward
			elseif art.achieved and art.bots then T("연습 성공!")
			elseif art.achieved then T("도전 성공!  ·  ") .. reward
			else T("다음에 다시 도전!")
		local ribbon = UI.box(panel, 4, 2, detailW - 2, 25, if art.achieved then UI.mint else UI.warm, 10)
		UI.text(ribbon, T(goal.title) .. "   /   " .. message, 3, 0, detailW - 8, 25, 15)
	end
	local chips = {}
	for i = 1, art.mode do
		local y = offset + 8 + math.floor((i - 1) / 2) * 54
		chips[i] = credit(app, panel, art, i, 4 + (i - 1) % 2 * detailW / 2, y, detailW / 2 - 7, 48, live)
	end
	local reactions = {}
	local y = chipsH + 6 + offset
	if live then
		local parent = if separate then UI.box(root, sheetX, h - 55, size, 48, nil) else panel
		local span = if separate then size else detailW
		for i, labelText in ipairs({ "😂", "❤️", "👏" }) do
			local bw = span / 3 - 7
			local b = UI.button(
				parent,
				"",
				5 + (i - 1) * span / 3,
				if separate then 0 else y,
				bw,
				46,
				UI.white,
				function()
					if not app.hidden[art.id] then
						app.send("React", art.id, i)
					end
				end
			)
			reactions[i] = { button = b, label = UI.text(b, labelText, 2, 0, bw - 4, 42, 20), emoji = labelText }
		end
		if not separate then
			y += 53
		end
	end
	local half = detailW / 2 - 6
	if art.review then
		for i, text in ipairs({ T("영구 숨김"), T("신고 기각") }) do
			UI.button(
				panel,
				text,
				if i == 1 then 4 else half + 11,
				y,
				half,
				46,
				if i == 1 then UI.coral else UI.white,
				function()
					app.confirm(text .. T(" 처리할까요?"), function()
						app.send("Admin", "review", art.id, i == 1)
					end)
				end
			)
		end
	else
		local saved = live and app.saved[art.id] and not app.hidden[art.id]
		local direct = live and not saved and not app.hidden[art.id]
		local reportW = if art.bots then 0 elseif direct then math.floor(detailW * 0.25) else half
		local actionsW = if art.bots then detailW - 2 else detailW - reportW - 12
		if live then
			if saved then
				shareButton(app, panel, art, 4, y, actionsW)
			elseif direct then
				local saveW = math.floor(actionsW * (if art.bots then 0.44 else 0.37))
				local submitW = actionsW - saveW - 9
				UI.button(
					panel,
					if saveW < 135 then T("저장") else T("내 작품에 저장"),
					4,
					y,
					saveW,
					46,
					UI.white,
					function()
						app.send("SaveArtwork", art.id)
					end,
					if saveW >= 94 then "works" else nil
				)
				UI.button(
					panel,
					if submitW < 137
						then T("퀴즈 출품 +") .. Config.Quiz.ArtistCoins
						else T("저장하고 출품 +") .. Config.Quiz.ArtistCoins,
					13 + saveW,
					y,
					submitW,
					46,
					UI.gold,
					function()
						app.confirm(
							T(
								"저장하고 출품할까요? 전원 동의 후 채택되면 퀴즈에 익명으로 나오고 각자 "
							)
								.. Config.Quiz.ArtistCoins
								.. T("코인을 받아요. 추천이 많으면 전당에 이름과 함께 걸려요."),
							function()
								if app.state.state == "Reveal" and app.state.id == art.id then
									app.send("SaveArtwork", art.id, true)
								end
							end
						)
					end,
					if submitW >= 152 then "quiz" else nil
				)
			else
				UI.button(panel, T("저장 불가"), 4, y, actionsW, 46, UI.faint, function() end)
			end
		else
			UI.button(panel, T("삭제"), 4, y, half, 46, UI.white, function()
				app.confirm(T("이 작품을 삭제할까요?"), function()
					app.send("DeleteArtwork", art.id)
				end)
			end, "close")
		end
		if not art.bots then
			UI.button(
				panel,
				if reportW >= 104 then T("신고 · 차단") else T("신고"),
				detailW - reportW + 1,
				y,
				reportW,
				46,
				UI.white,
				function()
					app.report = {}
					app.render()
				end,
				if reportW >= 100 then "report" else nil
			)
		end
	end
	local buttons = UI.box(root, dx - 3, footer, detailW + 10, 50, nil)
	y = 0
	if live then
		UI.button(buttons, T("다시 하기"), 4, y, half, 48, UI.mint, function()
			app.send("ExitMatch", art.id, true)
		end, "redo")
		UI.button(buttons, T("광장으로"), half + 11, y, half, 48, UI.paper, function()
			app.send("ExitMatch", art.id, false)
		end, "home")
	else
		if not art.review then
			shareButton(app, buttons, art, half + 11, y, half)
		end
		UI.button(buttons, T("목록으로"), 4, y, if art.review then detailW - 2 else half, 46, UI.mint, function()
			app.open(if art.review then "admin" else "works")
		end, "undo")
	end
	if app.report and not art.review then
		report(app, art)
	end
	local seen = table.clone(app.totals)
	local liked = table.clone(app.votes)
	local function tick()
		if not live then
			return
		end
		timer.Text = UI.time(art.deadline)
		for i, row in ipairs(reactions) do
			row.label.Text = row.emoji .. "  " .. tostring(app.totals[i] or 0)
			local total = app.totals[i] or 0
			if total > (seen[i] or 0) then
				Sound.play("pop")
				if not app.settings.reduce then
					Effects.emoji(root, row.emoji, sheetX + size * (i * 2 - 1) / 6, sheetY + height - 50)
				end
			end
			seen[i] = total
			local hit = app.reacted[i] == true
			row.button.BackgroundColor3 = if hit then UI.gold else UI.white
			UI.selected(row.button, hit)
		end
		local best = leader(app.votes, art.mode)
		for i, paint in pairs(chips) do
			local total = app.votes[i] or 0
			paint(total, app.voted == i, best == i)
			if total > (liked[i] or 0) then
				Sound.play("pop")
				if not app.settings.reduce then
					local spot = Math.region(art.mode, i)
					local px, py = (spot.x + spot.w / 2) / 256, (spot.y + spot.h / 2) / (art.mode * 64)
					Effects.emoji(root, "👍", sheetX + size * px, sheetY + height * py)
				end
			end
			liked[i] = total
		end
	end
	tick()
	return { tick = tick }
end

return Result
