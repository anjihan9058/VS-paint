--!strict
local Market = game:GetService("MarketplaceService")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Catalog)
local UI = require(script.Parent.UI)
local Art = require(script.Parent.PassArt)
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

local marks: { [string]: string } = { tools = "pen", title = "star", plaza = "home", paper = "works", frame = "heart" }

local function itemRow(app: any, list: ScrollingFrame, y: number, w: number, row: any)
	local item = Catalog.byId[row.id]
	local tile = UI.box(list, 4, y + 4, w - 10, 79, UI.white, 11)
	UI.outline(tile, 1.5, UI.faint)
	local compact = w < 366
	local badge = if compact then 32 else 55
	local sample = UI.box(tile, 8, (79 - badge) / 2, badge, badge, Color3.fromHex(item.tint), 9)
	if not Art.place(sample, item.pass, app.settings.fallback) then
		UI.mark(sample, marks[item.kind], (badge - 18) / 2, (badge - 18) / 2, 18)
	end
	local x = badge + 17
	local bw = if compact then 87 else 112
	local remaining = w - x - bw - 29
	UI.text(tile, item.label, x, 10, remaining, 28, 18, UI.ink, true)
	UI.text(tile, item.hint, x, 39, remaining, 26, 14, UI.muted, true)
	local function make(caption: string, color: Color3, fire: () -> ())
		return UI.button(tile, caption, w - bw - 19, 16, bw, 46, color, fire)
	end
	if row.own and item.kind ~= "tools" then
		make(if row.wearing then "착용 해제" else "착용", if row.wearing then UI.gold else UI.mint, function()
			app.send("Shop", "equip", row.id, not row.wearing)
		end)
	elseif row.own then
		UI.text(tile, "사용 중", w - bw - 19, 16, bw, 46, 16, UI.muted)
	elseif row.cost then
		make(tostring(row.cost) .. " 코인", UI.gold, function()
			app.confirm(item.label .. "  ·  " .. row.cost .. " 코인으로 살까요?", function()
				app.send("Shop", "buy", row.id, row.cost)
			end)
		end)
	elseif item.stat then
		local count = app.profile.stats[item.stat]
		UI.text(tile, string.format("%d / %d", count, item.goal), w - bw - 19, 16, bw, 46, 15, UI.muted)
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
		local b = make("", UI.sky, function()
			if not active then
				refresh()
			else
				app.send("Shop", "prompt", row.id)
			end
		end)
		caption = UI.text(b, "가격 조회 중", 3, 0, bw - 6, 46, 16)
		refresh()
	else
		UI.text(tile, if item.pass then "준비 중" else "기념품", w - bw - 19, 16, bw, 46, 15, UI.muted)
	end
end

function Shop.mount(app: any): any
	local title = "상점   ·   " .. tostring(app.profile.coins) .. " 코인"
	local panel, w, h = UI.modal(app, title, 610, 670, app.close)
	local categories = { "tools", "title", "paper", "plaza", "frame" }
	local pitch = (w - 20) / #categories
	for i, kind in ipairs(categories) do
		local selected = app.category == kind
		local b = UI.button(
			panel,
			Catalog.names[kind],
			12 + pitch * (i - 1),
			68,
			pitch - 5,
			44,
			if selected then UI.mint else UI.white,
			function()
				app.category = kind
				app.render()
			end
		)
		UI.selected(b, selected)
	end
	local rows = {}
	for _, row in ipairs(app.profile.shop.items) do
		if Catalog.byId[row.id].kind == app.category then
			table.insert(rows, row)
		end
	end
	local list = UI.scroll(panel, 9, 123, w - 18, h - 155, #rows * 88 + 6)
	for i, row in ipairs(rows) do
		itemRow(app, list, (i - 1) * 88, w - 21, row)
	end
	local foot = if #rows == 0
		then "현재 진열된 상품이 없어요."
		else "결제 전 Roblox 창에서 최종 가격을 확인하세요."
	UI.text(panel, foot, 10, h - 31, w - 20, 26, 13, UI.muted)
	return { cleanup = Art.release }
end

return Shop
