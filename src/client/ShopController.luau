--!strict
local T = require(script.Parent.Locale).text
-- The shop: a turntable with the chosen item, category tabs and a grid of cards.
local Market = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Catalog)
local UI = require(script.Parent.UI)
local Art = require(script.Parent.PassArt)
local Plate = require(script.Parent.PlateController)
local Plates = require(script.Parent.Plates)
local Stage = require(script.Parent.Stage)
local Shop = {}
local priceCache: { [number]: { at: number, label: string, active: boolean } } = {}

-- Prices are requested by the viewing client so regional and optimized prices match the native prompt.
local function price(id: number): (string, boolean)
	local last = priceCache[id]
	if last and os.clock() - last.at < 60 then
		return last.label, last.active
	end
	local ok, info = pcall(function()
		return Market:GetProductInfoAsync(id, Enum.InfoType.GamePass)
	end)
	if not ok or not info then
		return T("다시 조회"), false
	end
	local active = info.IsForSale == true and type(info.PriceInRobux) == "number"
	local label = if active then tostring(info.PriceInRobux) .. " Robux" else T("판매 중지")
	priceCache[id] = { at = os.clock(), label = label, active = active }
	return label, active
end

local function progress(app: any, item: any): number
	return app.profile.stats[item.stat] or 0
end

-- Short status for a card and the mark in front of it.
local function status(app: any, row: any, item: any): (string, string?)
	if row.wearing then
		return T("착용 중"), "done"
	elseif row.own then
		return if item.kind == "tools" then T("사용 중") else T("보유"), nil
	elseif row.cost then
		return tostring(row.cost), "star"
	elseif item.stat then
		return string.format("%d / %d", progress(app, item), item.goal), "lock"
	elseif item.rank then
		return if item.rank == "champion" then T("주간 1등") else "TOP 10", "crown"
	elseif row.passId then
		return "Robux", nil
	end
	return if item.pass then T("준비 중") else "기념품", nil
end

-- The main button under the preview.
local function action(app: any, parent: Instance, row: any, item: any, x: number, y: number, w: number, h: number)
	local function note(text: string)
		UI.box(parent, x, y, w, h, UI.faint, 14)
		UI.text(parent, text, x + 6, y, w - 12, h, 16, UI.muted)
	end
	if row.own and item.kind ~= "tools" then
		local caption, color = T("착용하기"), UI.mint
		if row.wearing then
			caption, color = T("벗기"), UI.white
		end
		UI.button(parent, caption, x, y, w, h, color, function()
			app.send("Shop", "equip", row.id, not row.wearing)
		end)
	elseif row.own then
		note(T("사용 중"))
	elseif row.cost then
		local short = row.cost - app.profile.coins
		if short > 0 then
			note(string.format(T("%d코인 부족"), short))
		else
			UI.button(parent, row.cost .. T("코인으로 사기"), x, y, w, h, UI.gold, function()
				app.confirm(item.label .. "  ·  " .. row.cost .. T("코인으로 살까요?"), function()
					app.send("Shop", "buy", row.id, row.cost)
				end)
			end)
		end
	elseif item.stat then
		local have = progress(app, item)
		local bar = UI.box(parent, x, y + 4, w, h - 8, UI.faint, 14)
		if have > 0 then
			UI.box(bar, 0, 0, math.max(28, w * math.min(1, have / item.goal)), h - 8, UI.mint, 14)
		end
		local goal = string.format("%d / %d", have, item.goal)
		UI.text(bar, if app.h < 410 and app.w > app.h then item.hint .. "  " .. goal else goal, 6, 0, w - 12, h - 8, 17)
	elseif item.rank then
		note(
			if item.rank == "champion"
				then T("이번 주 추천 1등에게 드려요")
				else T("누적 추천 TOP 10 전용")
		)
	elseif row.passId then
		local active, loading = false, false
		local caption: TextLabel
		local function refresh()
			if loading then
				return
			end
			loading = true
			task.spawn(function()
				local label, sale = price(row.passId)
				if caption.Parent then
					caption.Text = label
					active = sale
				end
				loading = false
			end)
		end
		local b = UI.button(parent, "", x, y, w, h, UI.sky, function()
			if not active then
				refresh()
			else
				app.send("Shop", "prompt", row.id)
			end
		end)
		b.Name = "Buy"
		caption = UI.text(b, T("가격 조회 중"), 6, 0, w - 12, h - 5, 19)
		refresh()
	else
		note(if item.pass then T("곧 판매를 시작해요") else T("운영자가 드리는 기념품이에요"))
	end
end

function Shop.mount(app: any): any
	local wide = app.w >= 640 or app.w > app.h
	local panel, w, h = UI.modal(
		app,
		T("상점"),
		if wide then 1080 else 560,
		if wide then 650 else 860,
		app.close,
		nil,
		if wide then 310 else 520
	)
	local me = Players.LocalPlayer
	local purse = UI.box(panel, w - 172, 10, 108, 38, UI.ink, 19)
	UI.mark(UI.box(purse, 5, 5, 28, 28, UI.gold, 14), "star", 6, 6, 16)
	UI.text(purse, tostring(app.profile.coins), 38, 0, 62, 38, 18, UI.white)

	-- The stage sits on the left of a wide window and on top of a narrow one.
	local stageW = if wide then math.floor(math.clamp(w * 0.32, 170, 345)) else w - 24
	local stageH = if wide then h - 84 else math.floor(math.clamp(h * 0.29, 176, 236))
	local stage = UI.box(panel, 12, 72, stageW, stageH, UI.warm, 18)
	stage.Name = "Stage"
	local gridX = if wide then stageW + 24 else 12
	local gridW = w - gridX - 12
	local tabTop = if wide then 72 else 72 + stageH + 10
	local perRow = if wide then #Catalog.kinds else 4
	local pitch = (gridW + 5) / perRow

	local rows: { any } = {}
	for _, row in ipairs(app.profile.shop.items) do
		if Catalog.byId[row.id].kind == app.category then
			table.insert(rows, row)
		end
	end
	local function find(id: string?): any
		for _, row in ipairs(rows) do
			if row.id == id then
				return row
			end
		end
		return nil
	end

	local cards: { [string]: TextButton } = {}
	local turn: ((number) -> ())? = nil
	local shine: ((number) -> ())? = nil
	local start = 0.4

	local notice = UI.text(panel, "", gridX, h - 28, gridW, 22, 13, UI.muted)
	local function show(row: any)
		app.pick = row.id
		for id, card in pairs(cards) do
			card.BackgroundColor3 = if id == row.id then UI.gold:Lerp(UI.white, 0.5) else UI.white
			UI.selected(card, id == row.id)
		end
		stage:ClearAllChildren()
		UI.corner(stage, 18)
		turn, shine = nil, nil
		local item = Catalog.byId[row.id]
		notice.Text = if row.passId and not row.own
			then T("최종 가격은 Roblox 결제 창에서 확인하세요.")
			elseif item.kind == "aura" then T("오라는 의상, 날개와 함께 착용할 수 있어요.")
			elseif item.rank then T("순위를 유지하는 동안 착용할 수 있어요.")
			elseif item.stat and not row.own then T("다른 플레이어와 함께 그려서 획득하세요.")
			else T("꾸미기는 HALF DRAW 안에서만 보여요.")
		local worn = (Catalog.worn :: any)[item.kind]
		local tryable = worn ~= nil and not row.own and (item.cost or item.pass)
		local artW = if wide then stageW - 16 else math.floor(stageW * 0.44)
		-- Low windows leave out the hint and put both buttons on one line.
		local low = wide and stageH < 300
		local foot = if not wide then 0 elseif low then 88 elseif tryable then 164 else 118
		local artH = stageH - 16 - foot
		local art = UI.box(stage, 8, 8, artW, artH, Stage.soft(item.tint), 14)
		art.ClipsDescendants = true
		local glow = math.min(artW, artH) * 0.86
		UI.box(art, (artW - glow) / 2, (artH - glow) / 2, glow, glow, UI.white, glow / 2).BackgroundTransparency = 0.55
		if worn then
			-- The item is shown together with everything the player already wears.
			local look: any = {}
			for kind, attribute in pairs(Catalog.worn :: { [string]: string }) do
				look[attribute] = app.profile.shop.equipped[kind]
			end
			look[worn] = item.id
			local plated = item.kind == "title" or item.kind == "plaza"
			start = if item.kind == "gear" then 2.55 elseif item.kind == "trail" then 2.3 else 0.4
			look.Trail = if item.kind == "trail" then item.id else nil
			local top = if plated then math.min(170, artH * 0.5) else 0
			if item.kind == "title" and (artH < 180 or artW < 155) then
				shine = Plate.tile(art, item, 2, 2, artW - 4, artH - 4, app.settings.reduce)
			else
				turn = Stage.figure(art, 0, top, artW, artH - top, look, me, start)
				if plated then
					shine = Plate.preview(art, me.DisplayName, look, artW, top + 8, app.settings.reduce)
				end
			end
		else
			local size = math.min(artW, artH) * 0.7
			Stage.picture(app, art, item, me.DisplayName, (artW - size) / 2, (artH - size) / 2, size, size)
		end
		local x = if wide then 10 else artW + 20
		local y = if wide then artH + 12 else 12
		local room = if wide then stageW - 20 else stageW - artW - 32
		UI.text(stage, item.label, x, y, room, 28, 21, nil, not wide)
		UI.text(stage, item.hint, x, y + 28, room, 20, 14, UI.muted, not wide).Visible = not low
		local line = stageH - 54
		local half = low and tryable
		local buyW = if half then (room - 6) / 2 else room
		action(app, stage, row, item, x + room - buyW, line, buyW, 46)
		if tryable then
			local top, tall = if half then line else line - 48, if half then 46 else 42
			UI.button(stage, T("입어보기"), x, top, buyW, tall, UI.white, function()
				app.send("TryOn", row.id)
			end, if half then nil else Stage.marks[item.kind])
		end
	end

	for i, kind in ipairs(Catalog.kinds) do
		local selected = app.category == kind
		local x = gridX + pitch * ((i - 1) % perRow)
		local y = tabTop + math.floor((i - 1) / perRow) * 47
		local color = if selected then UI.mint else UI.white
		local caption = (Catalog.names :: any)[kind]
		local b = UI.button(panel, caption, x, y, pitch - 5, 42, color, function()
			app.category = kind
			app.pick = nil
			app.render()
		end)
		UI.selected(b, selected)
	end

	local gridY = tabTop + (if wide then 52 else 99)
	local gridH = h - gridY - 30
	-- Costumes and back gear get tall cards, so the figures are easy to compare.
	local figure = app.category == "outfit" or app.category == "gear" or app.category == "aura"
	local most = math.max(
		2,
		math.floor(
			(gridW - 6) / (if figure then (if wide then 116 else 150) elseif app.category == "title" then 166 else 128)
		)
	)
	local columns = if figure then math.clamp(#rows, 2, most) else most
	local cardW = math.floor(math.min((gridW - 10) / columns, 210))
	local lines = math.ceil(#rows / columns)
	local cardH = math.floor(math.clamp((gridH - 8) / lines - 6, 136, if figure then 250 else 150))
	local list = UI.scroll(panel, gridX, gridY, gridW, gridH, lines * (cardH + 6) + 8)
	for i, row in ipairs(rows) do
		local item = Catalog.byId[row.id]
		local x = 3 + (i - 1) % columns * cardW
		local y = 4 + math.floor((i - 1) / columns) * (cardH + 6)
		local card = UI.button(list, "", x, y, cardW - 7, cardH - 2, UI.white, function()
			show(row)
		end)
		card.Name = "Item"
		cards[row.id] = card
		local artH = cardH - 62
		local art = UI.box(card, 7, 7, cardW - 21, artH, Stage.soft(item.tint), 11)
		art.ClipsDescendants = true
		Stage.picture(app, art, item, me.DisplayName, 3, 3, cardW - 27, artH - 6)
		UI.text(card, item.label, 6, artH + 8, cardW - 19, 22, 15)
		local text, mark = status(app, row, item)
		local span = math.min(cardW - 24, Plates.width(text, 14) + (if mark then 54 else 32))
		local chip = UI.box(card, (cardW - 7 - span) / 2, artH + 30, span, 21, if row.own then UI.mint else UI.ink, 11)
		if mark then
			UI.mark(chip, mark, 9, 4, 13, if row.own then UI.ink else UI.gold)
		end
		local left = if mark then 25 else 6
		UI.text(chip, text, left, 0, span - left - 6, 21, 14, if row.own then UI.ink else UI.white)
	end

	-- Open on the requested item, then on what is worn, then on the first card.
	local chosen = find(app.pick) or find(app.profile.shop.equipped[app.category]) or rows[1]
	if chosen then
		show(chosen)
		-- Bring the chosen card into view.
		local line = math.floor(((table.find(rows, chosen) or 1) - 1) / columns)
		list.CanvasPosition = Vector2.new(0, math.max(0, (line + 1) * (cardH + 6) + 8 - gridH))
	else
		UI.text(stage, T("현재 진열된 상품이 없어요."), 10, 0, stageW - 20, stageH, 17, UI.muted)
	end
	local begun = os.clock()
	return {
		cleanup = Art.release,
		tick = function()
			local t = os.clock() - begun
			if turn and not app.settings.reduce then
				turn(start + t * 0.5)
			end
			if shine and not app.settings.reduce then
				shine(t)
			end
		end,
	}
end

return Shop
