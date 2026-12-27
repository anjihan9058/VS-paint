--!strict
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
		return "다시 조회", false
	end
	local active = info.IsForSale == true and type(info.PriceInRobux) == "number"
	local label = if active then tostring(info.PriceInRobux) .. " Robux" else "판매 중지"
	priceCache[id] = { at = os.clock(), label = label, active = active }
	return label, active
end

local marks: { [string]: string } = {
	tools = "pen",
	title = "star",
	plaza = "tag",
	paper = "works",
	frame = "heart",
	outfit = "shirt",
	gear = "brush",
	trail = "paw",
}

local function soft(tint: string): Color3
	return Color3.fromHex(tint):Lerp(UI.white, 0.45)
end

-- What the item looks like, at any size.
local function picture(app: any, parent: Instance, item: any, x: number, y: number, w: number, h: number)
	local size = math.min(w, h)
	local left, top = x + (w - size) / 2, y + (h - size) / 2
	if item.kind == "outfit" then
		Stage.figure(parent, x, y, w, h, { Outfit = item.id }, false, 0.45)
	elseif item.kind == "gear" then
		Stage.figure(parent, x, y, w, h, { Gear = item.id }, false, 2.55)
	elseif item.kind == "trail" then
		Stage.figure(parent, x, y, w, h, { Trail = item.id }, false, 0.5)
	elseif item.kind == "title" then
		Plates.draw(parent, item, x + w / 2, y + h / 2, w - 8, math.min(34, h * 0.5), true)
	elseif item.kind == "plaza" then
		local tag = UI.box(parent, x + 6, y + h / 2 - 16, w - 12, 32, Color3.fromHex(item.tint), 16)
		UI.outline(tag, 2.5)
		UI.text(tag, Players.LocalPlayer.DisplayName, 9, 0, w - 30, 32, 17)
	elseif item.kind == "paper" then
		local sheet = UI.box(parent, left + size * 0.12, top + 2, size * 0.76, size - 4, Color3.fromHex(item.tint), 8)
		UI.outline(sheet, 2.5)
		local page = UI.box(sheet, size * 0.08, size * 0.2, size * 0.6, size * 0.6, UI.white, 5)
		UI.mark(page, "cat", size * 0.08, size * 0.14, size * 0.44)
	elseif item.kind == "frame" then
		local frame = UI.box(parent, left + 3, top + 3, size - 6, size - 6, Color3.fromHex(item.tint), 7)
		UI.outline(frame, 2.5)
		local page = UI.box(frame, size * 0.1, size * 0.1, size * 0.8 - 6, size * 0.8 - 6, UI.white, 2)
		UI.mark(page, "cat", size * 0.12, size * 0.2, size * 0.52)
	else
		local tile = UI.box(parent, left + 2, top + 2, size - 4, size - 4, Color3.fromHex(item.tint), 12)
		if not Art.place(tile, item.pass, app.settings.fallback) then
			UI.mark(tile, marks[item.kind], size * 0.22, size * 0.22, size * 0.5)
		end
	end
end

-- Short status for a card and the mark in front of it.
local function status(app: any, row: any, item: any): (string, string?)
	if row.wearing then
		return "착용 중", "done"
	elseif row.own then
		return if item.kind == "tools" then "사용 중" else "보유", nil
	elseif row.cost then
		return tostring(row.cost), "star"
	elseif item.stat then
		return string.format("%d / %d", app.profile.stats[item.stat] or 0, item.goal), "lock"
	elseif item.rank then
		return if item.rank == "champion" then "주간 1등" else "TOP 10", "crown"
	elseif row.passId then
		return "Robux", nil
	end
	return if item.pass then "준비 중" else "기념품", nil
end

-- The main button under the preview.
local function action(app: any, parent: Instance, row: any, item: any, x: number, y: number, w: number, h: number)
	local function note(text: string)
		UI.box(parent, x, y, w, h, UI.warm, 14)
		UI.text(parent, text, x + 6, y, w - 12, h, 16, UI.muted)
	end
	if row.own and item.kind ~= "tools" then
		UI.button(
			parent,
			if row.wearing then "벗기" else "착용하기",
			x,
			y,
			w,
			h,
			if row.wearing then UI.white else UI.mint,
			function()
				app.send("Shop", "equip", row.id, not row.wearing)
			end
		)
	elseif row.own then
		note("사용 중")
	elseif row.cost then
		local short = row.cost - app.profile.coins
		if short > 0 then
			note(string.format("%d코인 더 모으면 살 수 있어요", short))
		else
			UI.button(parent, row.cost .. "코인으로 사기", x, y, w, h, UI.gold, function()
				app.confirm(item.label .. "  ·  " .. row.cost .. "코인으로 살까요?", function()
					app.send("Shop", "buy", row.id, row.cost)
				end)
			end)
		end
	elseif item.stat then
		local have = app.profile.stats[item.stat] or 0
		local bar = UI.box(parent, x, y + 4, w, h - 8, UI.warm, 14)
		UI.box(bar, 0, 0, math.max(28, w * math.min(1, have / item.goal)), h - 8, UI.mint, 14)
		UI.text(bar, string.format("%d / %d", have, item.goal), 6, 0, w - 12, h - 8, 17)
	elseif item.rank then
		note(
			if item.rank == "champion"
				then "주간 추천 1등만 쓸 수 있어요"
				else "누적 추천 10등 안만 쓸 수 있어요"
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
		caption = UI.text(b, "가격 조회 중", 6, 0, w - 12, h - 5, 19)
		refresh()
	else
		note(if item.pass then "판매 준비 중이에요" else "운영자가 드리는 기념품이에요")
	end
end

function Shop.mount(app: any): any
	local wide = app.w >= 640
	local panel, w, h = UI.modal(app, "상점", if wide then 960 else 560, if wide then 520 else 800, app.close)
	local purse = UI.box(panel, w - 172, 10, 108, 38, UI.ink, 19)
	UI.mark(UI.box(purse, 5, 5, 28, 28, UI.gold, 14), "star", 6, 6, 16)
	UI.text(purse, tostring(app.profile.coins), 38, 0, 62, 38, 18, UI.white)

	-- The stage sits on the left of a wide window and on top of a narrow one.
	local stageW = if wide then math.floor(math.clamp(w * 0.31, 210, 290)) else w - 24
	local stageH = if wide then h - 84 else math.floor(math.clamp(h * 0.3, 176, 230))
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

	local function show(row: any)
		app.pick = row.id
		for id, card in pairs(cards) do
			card.BackgroundColor3 = if id == row.id then UI.gold:Lerp(UI.white, 0.55) else UI.white
			UI.selected(card, id == row.id)
		end
		stage:ClearAllChildren()
		UI.corner(stage, 18)
		turn, shine = nil, nil
		local item = Catalog.byId[row.id]
		local worn = Catalog.worn[item.kind]
		local tryable = worn ~= nil and not row.own and (item.cost or item.pass)
		local artW = if wide then stageW - 16 else math.floor(stageW * 0.44)
		local foot = if wide then (if tryable then 176 else 126) else 0
		local artH = stageH - 16 - foot
		local art = UI.box(stage, 8, 8, artW, artH, soft(item.tint), 14)
		art.ClipsDescendants = true
		local glow = math.min(artW, artH) * 0.86
		UI.box(art, (artW - glow) / 2, (artH - glow) / 2, glow, glow, UI.white, glow / 2).BackgroundTransparency = 0.55
		if worn then
			local look: any = {}
			for kind, attribute in pairs(Catalog.worn) do
				look[attribute] = app.profile.shop.equipped[kind]
			end
			look[worn] = item.id
			local plated = item.kind == "title" or item.kind == "plaza"
			start = if item.kind == "gear" then 2.55 elseif item.kind == "trail" then 0.7 else 0.4
			look.Trail = if item.kind == "trail" then item.id else nil
			local top = if plated then math.min(76, artH * 0.4) else 0
			turn = Stage.figure(art, 0, top, artW, artH - top, look, true, start)
			if plated then
				local root = UI.box(art, 0, 0, 330, 124, nil)
				root.AnchorPoint = Vector2.new(0.5, 1)
				root.Position = UDim2.fromOffset(artW / 2, top + 14)
				local scale = Instance.new("UIScale")
				scale.Scale = math.min(1, artW / 300)
				scale.Parent = root
				shine = Plate.paint(root, Players.LocalPlayer.DisplayName, look)
			end
		else
			local size = math.min(artW, artH) * 0.7
			picture(app, art, item, (artW - size) / 2, (artH - size) / 2, size, size)
		end
		local x = if wide then 10 else artW + 20
		local y = if wide then artH + 14 else 12
		local room = if wide then stageW - 20 else stageW - artW - 32
		UI.text(stage, item.label, x, y, room, 30, 22, nil, wide == false)
		UI.text(stage, item.hint, x, y + 30, room, 22, 15, UI.muted, wide == false)
		local line = stageH - 56
		action(app, stage, row, item, x, line, room, 46)
		if tryable then
			UI.button(stage, "입어보기", x, line - 52, room, 44, UI.white, function()
				app.send("TryOn", row.id)
			end, marks[item.kind])
		end
	end

	for i, kind in ipairs(Catalog.kinds) do
		local selected = app.category == kind
		local b = UI.button(
			panel,
			Catalog.names[kind],
			gridX + pitch * ((i - 1) % perRow),
			tabTop + math.floor((i - 1) / perRow) * 47,
			pitch - 5,
			42,
			if selected then UI.mint else UI.white,
			function()
				app.category = kind
				app.pick = nil
				app.render()
			end
		)
		UI.selected(b, selected)
	end

	local gridY = tabTop + (if wide then 52 else 99)
	local gridH = h - gridY - 30
	local columns = math.max(2, math.floor((gridW - 6) / (if wide then 132 else 108)))
	local cardW = math.floor((gridW - 10) / columns)
	local cardH = if wide then 142 else 128
	local list = UI.scroll(panel, gridX, gridY, gridW, gridH, math.ceil(#rows / columns) * (cardH + 6) + 8)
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
		local art = UI.box(card, 7, 7, cardW - 21, artH, soft(item.tint), 11)
		art.ClipsDescendants = true
		picture(app, art, item, 3, 3, cardW - 27, artH - 6)
		UI.text(card, item.label, 6, artH + 8, cardW - 19, 22, 15)
		local text, mark = status(app, row, item)
		local span = math.min(cardW - 24, Plates.width(text, 14) + (if mark then 40 else 24))
		local chip = UI.box(card, (cardW - 7 - span) / 2, artH + 30, span, 21, if row.own then UI.mint else UI.ink, 11)
		local ink = if row.own then UI.ink else UI.white
		if mark then
			UI.mark(chip, mark, 9, 4, 13, if row.own then UI.ink else UI.gold)
		end
		UI.text(chip, text, if mark then 25 else 6, 0, span - (if mark then 31 else 12), 21, 14, ink)
	end
	UI.text(
		panel,
		"결제 전 Roblox 창에서 최종 가격을 확인하세요.",
		gridX,
		h - 28,
		gridW,
		22,
		13,
		UI.muted
	)

	-- Open on the requested item, then on what is worn, then on the first card.
	local chosen = find(app.pick) or find(app.profile.shop.equipped[app.category]) or rows[1]
	if chosen then
		show(chosen)
	else
		UI.text(stage, "현재 진열된 상품이 없어요.", 10, 0, stageW - 20, stageH, 17, UI.muted)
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
