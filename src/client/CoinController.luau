--!strict
local T = require(script.Parent.Locale).text
-- The wallet in the shop header and the page that sells coins for Robux.
local UI = require(script.Parent.UI)
local Prices = require(script.Parent.Prices)
local Coins = {}

-- Coins the player has. A plus sign opens the coin page while packs are on sale.
function Coins.purse(app: any, panel: Instance, w: number, more: (() -> ())?)
	local sale = more ~= nil and #app.profile.shop.packs > 0
	local span = if sale then 104 else 108
	local left = w - 64 - span - (if sale then 48 else 0)
	local purse = UI.box(panel, left, 10, span, 38, UI.ink, 19)
	UI.mark(UI.box(purse, 5, 5, 28, 28, UI.gold, 14), "star", 6, 6, 16)
	UI.text(purse, Prices.number(app.profile.coins), 38, 0, span - 46, 38, 18, UI.white)
	if sale and more then
		local b = UI.button(panel, "+", w - 108, 6, 44, 44, UI.mint, more)
		b.Name = "MoreCoins"
	end
end

-- A heap that grows with the pack.
local function heap(parent: Instance, x: number, y: number, w: number, h: number, count: number)
	local size = math.min(30, h * 0.42)
	local rows = if count <= 1 then { 1 } elseif count == 2 then { 2 } elseif count == 3 then { 3, 2 } else { 4, 3, 2 }
	local step = size * 0.56
	local base = y + (h + (#rows - 1) * step - size) / 2
	for line, amount in ipairs(rows) do
		for i = 1, amount do
			local cx = x + w / 2 + (i - (amount + 1) / 2) * size * 0.86
			local coin = UI.box(parent, cx - size / 2, base - (line - 1) * step, size, size, UI.gold, size / 2)
			UI.outline(coin, 2)
			UI.mark(coin, "star", size * 0.24, size * 0.24, size * 0.52)
		end
	end
end

local function priceButton(app: any, card: Instance, pack: any, x: number, y: number, w: number, h: number)
	local active, loading = false, false
	local caption: TextLabel
	local function refresh()
		if loading then
			return
		end
		loading = true
		task.spawn(function()
			local label, sale = Prices.get(pack.id, Enum.InfoType.Product)
			loading = false
			if caption.Parent then
				caption.Text = label
				active = sale
			end
		end)
	end
	local b = UI.button(card, "", x, y, w, h, UI.sky, function()
		if active then
			app.send("Shop", "pack", pack.key)
		else
			refresh()
		end
	end)
	b.Name = "Buy"
	caption = UI.text(b, T("가격 조회 중"), 4, 0, w - 8, h - 5, 18)
	refresh()
end

function Coins.mount(app: any)
	local packs = app.profile.shop.packs
	local wide = app.w >= 640 or app.w > app.h
	local panel, w, h = UI.modal(
		app,
		T("코인 충전"),
		if wide then 760 else 430,
		if wide then 400 else 560,
		function()
			app.open("shop")
		end,
		nil,
		if wide then 310 else 500
	)
	Coins.purse(app, panel, w)
	local foot = 52
	local top = 70
	local columns = if wide then math.max(1, #packs) else 2
	local lines = math.max(1, math.ceil(#packs / columns))
	local cardW = math.floor((w - 24) / columns)
	local cardH = math.floor((h - top - foot) / lines)
	for i, pack in ipairs(packs) do
		local x = 12 + (i - 1) % columns * cardW
		local y = top + math.floor((i - 1) / columns) * cardH
		local card = UI.box(panel, x + 4, y + 4, cardW - 8, cardH - 8, UI.white, 16)
		card.Name = "Pack"
		UI.outline(card, 2.5)
		local artH = cardH - 8 - 100
		local art = UI.box(card, 8, 8, cardW - 24, artH, UI.warm, 12)
		heap(art, 0, 0, cardW - 24, artH, i)
		UI.text(card, Prices.number(pack.coins) .. T("코인"), 6, artH + 12, cardW - 20, 28, 22)
		priceButton(app, card, pack, 8, cardH - 8 - 54, cardW - 24, 46)
	end
	if #packs == 0 then
		UI.text(panel, T("지금은 코인을 팔지 않아요."), 12, top, w - 24, h - top - foot, 18, UI.muted)
	end
	local note = T(
		"코인은 HALF DRAW 안에서만 쓰고 Robux로 되돌릴 수 없어요. 그림을 완성하거나 퀴즈를 맞혀도 모을 수 있어요."
	)
	UI.wrap(UI.text(panel, note, 16, h - foot + 4, w - 32, foot - 12, 13, UI.muted), 13)
end

return Coins
