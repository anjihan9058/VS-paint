--!strict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Math = require(Shared.CanvasMath)
local Topics = require(Shared.Topics)
local Config = require(Shared.Config)
local UI = require(script.Parent.UI)
local Renderer = require(script.Parent.CanvasRenderer)
local Result = {}

local function name(art: any, index: number): string
	if art.labels then
		return art.labels[index]
	end
	local id = art.participants[index]
	if id == 0 then
		return "빈 자리"
	end
	local player = Players:GetPlayerByUserId(id)
	return if player then player.DisplayName else "#" .. tostring(id)
end

local function report(app: any, art: any)
	local form = app.report
	local panel, width, height = UI.modal(app, "신고 및 차단", 456, 552, function()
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
	UI.text(list, "어느 부분인가요?", 5, 0, w - 8, 27, 15, UI.muted, true)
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
	UI.text(list, "신고 사유", 6, y, w - 8, 30, 15, UI.muted, true)
	y += 35
	for i, label in ipairs(Config.Reasons) do
		local half = w / 2
		reasons[i] = UI.button(
			list,
			label,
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
	UI.button(list, "신고하고 그림 숨기기", 4, y, w - 4, 46, UI.coral, function()
		if not form.slot or not form.reason then
			app.toast("다른 참여자의 영역과 사유를 골라 주세요.")
			return
		end
		app.hidden[art.id] = true
		app.send("Report", art.id, form.slot, form.reason)
		app.report = nil
		app.render()
	end, "report")
	UI.button(list, "사용자 차단 및 매칭 제외", 4, y + 54, w - 4, 46, UI.paper, function()
		if not form.slot then
			app.toast("먼저 차단할 사용자를 골라 주세요.")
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

local function renderImage(app: any, root: Frame, art: any, x: number, y: number, size: number)
	local color = app.tint("frame", UI.gold)
	local body = UI.card(root, x - 7, y - 7, size + 14, size + 14, color, 9)
	local inset = UI.box(body, 7, 7, size, size, UI.white)
	if app.hidden[art.id] then
		UI.text(inset, "숨긴 작품", 5, 0, size - 10, size, 21, UI.muted)
		return
	end
	local image = Renderer.new(inset, 128, 128, app.settings.fallback)
	local step = image.write(art.pixels)
	if step > 1 then
		app.toast("축소 미리보기예요. 원본은 유지돼요.")
	end
	if not app.settings.reduce and not app.played[art.id] and art.state == "Reveal" then
		app.played[art.id] = true
		for slot = 1, art.mode do
			local region = Math.region(art.mode, slot)
			local xx, yy = size * region.x / 128, size * region.y / 128
			local cover =
				UI.box(inset, xx, yy, size / 2, size * region.h / 128, if slot % 2 == 1 then UI.coral else UI.mint)
			cover.ZIndex = 3
			local goal = UDim2.fromOffset(if slot % 2 == 1 then 0 else size, yy)
			local tween =
				TweenService:Create(cover, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(0, size * region.h / 128),
					Position = goal,
				})
			tween.Completed:Connect(function()
				cover:Destroy()
			end)
			tween:Play()
		end
	end
end

function Result.mount(app: any): any
	local w, h = app.w, app.h
	local live = app.state.state == "Reveal"
	local art = if live then app.state else app.art
	local root = UI.box(app.root, 0, 0, w, h, UI.paper)
	root.Active = true
	local wide = w >= 534 and w > h * 1.17
	local detailW = math.min(if wide then math.min(w * 0.46, 358) else w - 22, 466)
	local detailH = if live then 218 else 166
	local marginTop = if wide then 16 else 57
	local available = if wide then h - 36 else h - marginTop - detailH - 26
	local size = math.floor(math.max(58, math.min(available, if wide then w - detailW - 55 else w - 44, 640)))
	local groupX = (w - detailW - size - 32) / 2
	local sheetX = if wide then groupX else (w - size) / 2
	local sheetY = if wide then (h - size) / 2 else marginTop + math.max(0, (available - size) / 2)
	local dx = if wide then groupX + size + 32 else (w - detailW) / 2
	local dy = if wide then math.max(0, (h - detailH - 42) / 2) else sheetY + size + 12
	local label = if live then "완성!" elseif art.review then "신고 검토" else "내 작품"
	local titleX = if wide then dx else 8
	local titleY = if wide then dy else 3
	local titleW = if wide then detailW else w - 16
	UI.text(root, label .. "  ·  " .. Topics[art.topicId], titleX + 4, titleY, titleW - 78, 40, 23, nil, true)
	local timer = UI.text(root, "", titleX + titleW - 72, titleY, 68, 40, 19, UI.red)
	renderImage(app, root, art, sheetX, sheetY, size)
	local baseY = if wide then dy + 42 else dy
	local panel = UI.scroll(root, dx - 3, baseY, detailW + 10, math.min(h - baseY - 3, detailH + 5), detailH)
	for i = 1, art.mode do
		local y = 2 + math.floor((i - 1) / 2) * 22
		local text = Math.region(art.mode, i).label .. " · " .. name(art, i)
		UI.text(
			panel,
			text,
			4 + (i - 1) % 2 * detailW / 2,
			y,
			detailW / 2 - 4,
			if art.mode == 2 then 41 else 20,
			14,
			UI.muted
		)
	end
	local reactions = {}
	local y = 51
	if live then
		for i, labelText in ipairs({ "😂", "❤️", "👏" }) do
			local bw = detailW / 3 - 7
			local b = UI.button(panel, "", 5 + (i - 1) * detailW / 3, y, bw, 46, UI.white, function()
				if not app.hidden[art.id] then
					app.send("React", art.id, i)
				end
			end)
			reactions[i] = { button = b, label = UI.text(b, labelText, 2, 0, bw - 4, 46, 18), emoji = labelText }
		end
		y += 53
	end
	local half = detailW / 2 - 6
	if art.review then
		for i, text in ipairs({ "영구 숨김", "신고 기각" }) do
			UI.button(
				panel,
				text,
				if i == 1 then 4 else half + 11,
				y,
				half,
				46,
				if i == 1 then UI.coral else UI.white,
				function()
					app.confirm(text .. " 처리할까요?", function()
						app.send("Admin", "review", art.id, i == 1)
					end)
				end
			)
		end
	else
		if live then
			local saved = app.saved[art.id] or app.hidden[art.id]
			UI.button(
				panel,
				if saved
					then "저장" .. (if app.saved[art.id] then " 완료" else " 불가")
					else "내 작품에 저장",
				4,
				y,
				half,
				46,
				if saved then UI.faint else UI.gold,
				function()
					if not saved then
						app.send("SaveArtwork", art.id)
					end
				end,
				"works"
			)
		else
			UI.button(panel, "삭제", 4, y, half, 46, UI.white, function()
				app.confirm("이 작품을 삭제할까요?", function()
					app.send("DeleteArtwork", art.id)
				end)
			end, "close")
		end
		UI.button(panel, "신고 · 차단", half + 11, y, half, 46, UI.white, function()
			app.report = {}
			app.render()
		end, "report")
	end
	y += 54
	if live then
		UI.button(panel, "다시 하기", 4, y, half, 48, UI.mint, function()
			app.send("ExitMatch", art.id, true)
		end, "redo")
		UI.button(panel, "광장으로", half + 11, y, half, 48, UI.paper, function()
			app.send("ExitMatch", art.id, false)
		end, "home")
	else
		UI.button(panel, "목록으로", 4, y, detailW - 2, 46, UI.mint, function()
			app.open(if art.review then "admin" else "works")
		end, "undo")
	end
	if app.report and not art.review then
		report(app, art)
	end
	local function tick()
		if not live then
			return
		end
		timer.Text = UI.time(art.deadline)
		for i, row in ipairs(reactions) do
			row.label.Text = row.emoji .. "  " .. tostring(app.totals[i] or 0)
			local hit = app.reacted[i] == true
			row.button.BackgroundColor3 = if hit then UI.gold else UI.white
			UI.selected(row.button, hit)
		end
	end
	tick()
	return { tick = tick }
end

return Result
