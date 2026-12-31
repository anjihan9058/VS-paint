--!strict
local T = require(script.Parent.Locale).text
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Catalog = require(script.Parent.LocalCatalog)
local UI = require(script.Parent.UI)
local Art = require(script.Parent.PassArt)
local Lock = require(script.Parent.InputLock)
local Stage = require(script.Parent.Stage)
local Admin = {}

local function field(parent: ScrollingFrame, x: number, y: number, w: number, hint: string, initial: string?): TextBox
	local input = Instance.new("TextBox")
	UI.place(input, x, y, w, 46)
	input.ClearTextOnFocus = false
	input.Text = initial or ""
	input.PlaceholderText = hint
	input.PlaceholderColor3 = UI.muted
	input.BackgroundColor3 = UI.white
	input.TextColor3 = UI.ink
	input.TextSize = 16
	input.FontFace = UI.font
	input.MultiLine = false
	UI.corner(input, 9)
	UI.outline(input, 1.5)
	input.Parent = parent
	return input
end

local function visible(app: any, item: any): boolean
	local flag = app.catalog.listed[item.id]
	return if flag == nil then not item.hidden else flag
end

local function wear(app: any, item: any, on: boolean)
	if on then
		-- Remember which side to show when the window closes.
		app.adminFront = item.kind ~= "gear" and item.kind ~= "trail"
	end
	app.send("Admin", "wear", item.id, on)
end

local function leave(app: any)
	app.close()
	if app.adminFront ~= nil then
		Lock.show(app.adminFront)
		app.adminFront = nil
	end
end

-- Every item in the game, one tap to put on and one to take off. Nothing is bought, earned or saved.
local function closet(app: any, panel: Frame, w: number, h: number): any
	-- On a phone held sideways the kinds scroll along, or less than one row of cards would fit.
	local low = h < 400
	local perRow = if w >= 480 then #Catalog.kinds else 4
	local tabs = math.ceil(#Catalog.kinds / perRow) * 47
	local top = if low then 116 else 120 + tabs
	local head = if low then tabs else 0
	local rows: { any } = {}
	for _, item in ipairs(Catalog.items) do
		if item.kind == app.adminKind then
			table.insert(rows, item)
		end
	end
	local columns = math.max(2, math.floor((w - 24) / 128))
	local cardW, cardH = (w - 26) / columns, 136
	local canvas = head + 54 + math.ceil(#rows / columns) * (cardH + 6) + 6
	local s = UI.scroll(panel, 9, top, w - 18, h - top - 10, canvas)
	local kindY, edge = if low then 2 else 120, if low then 3 else 13
	local pitch = (w - (if low then 30 else 22)) / perRow
	for i, kind in ipairs(Catalog.kinds) do
		local x, y = edge + (i - 1) % perRow * pitch, kindY + math.floor((i - 1) / perRow) * 47
		local on = app.adminKind == kind
		local color = if on then UI.mint else UI.white
		UI.selected(
			UI.button(if low then s else panel, (Catalog.names :: any)[kind], x, y, pitch - 5, 42, color, function()
				app.adminKind = kind
				app.adminScroll = 0
				app.render()
			end),
			on
		)
	end
	local note = UI.text(s, "", 6, head + 2, w - 160, 44, 14, UI.muted, true)
	UI.button(s, T("모두 벗기"), w - 146, head + 3, 118, 42, UI.white, function()
		app.send("Admin", "wear", "", false)
	end)
	local marks: { [string]: any } = {}
	for i, item in ipairs(rows) do
		local x = 3 + (i - 1) % columns * cardW
		local y = head + 54 + math.floor((i - 1) / columns) * (cardH + 6)
		local card = UI.button(s, "", x, y, cardW - 7, cardH, UI.white, function()
			wear(app, item, app.borrowed[item.kind] ~= item.id)
		end)
		card.Name = "Item"
		local art = UI.box(card, 7, 7, cardW - 21, 78, Stage.soft(item.tint), 11)
		art.ClipsDescendants = true
		Stage.picture(app, art, item, Players.LocalPlayer.DisplayName, 3, 3, cardW - 27, 72)
		UI.text(card, item.label, 6, 87, cardW - 19, 22, 15)
		marks[item.id] = { card = card, state = UI.text(card, "", 6, 109, cardW - 19, 20, 13, UI.muted) }
	end
	local function worn()
		local count = 0
		for _ in pairs(app.borrowed) do
			count += 1
		end
		note.Text = if count > 0
			then count .. T("개 입어보는 중")
			else T("누르면 바로 입어요. 저장되지 않아요.")
		for id, mark in pairs(marks) do
			local on = app.borrowed[app.adminKind] == id
			mark.card.BackgroundColor3 = if on then UI.gold:Lerp(UI.white, 0.5) else UI.white
			mark.state.Text = if on then T("입어보는 중") else T("입어보기")
			UI.selected(mark.card, on)
		end
	end
	worn()
	-- Come back to the same place after looking at the clothes in the plaza.
	s.CanvasPosition = Vector2.new(0, app.adminScroll or 0)
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		app.adminScroll = s.CanvasPosition.Y
	end)
	return { worn = worn, cleanup = Art.release }
end

local function details(app: any, parent: Frame, width: number, height: number)
	local item = Catalog.byId[app.adminItem]
	local s = UI.scroll(parent, 8, 68, width - 16, height - 78, 520)
	local w = width - 34
	local banner = UI.box(s, 6, 3, w, 64, Color3.fromHex(item.tint), 12)
	UI.text(banner, Catalog.names[item.kind] .. "   /   " .. item.label, 9, 0, w - 18, 38, 19, UI.ink, true)
	UI.text(banner, item.hint, 10, 34, w - 19, 23, 14, UI.ink2, true)
	local wearing = app.borrowed[item.kind] == item.id
	UI.button(
		s,
		if wearing then T("입어보는 중  ·  벗기") else T("내가 입어보기"),
		6,
		80,
		w,
		46,
		if wearing then UI.mint else UI.gold,
		function()
			wear(app, item, not wearing)
		end
	)
	local listed = visible(app, item)
	local rev = app.catalog.revision
	UI.button(
		s,
		if listed then T("진열 중  ·  상점에서 숨기기") else T("숨김  ·  다시 진열하기"),
		6,
		137,
		w,
		46,
		if listed then UI.mint else UI.white,
		function()
			app.send("Admin", "list", item.id, not listed, rev)
		end
	)
	if item.cost then
		local input = field(s, 6, 196, w - 114, T("코인"), tostring(app.catalog.prices[item.id] or item.cost))
		UI.button(s, T("가격 저장"), w - 97, 196, 103, 46, UI.gold, function()
			local n = tonumber(input.Text)
			if n and n % 1 == 0 and n >= 1 and n <= 99999 then
				app.confirm(item.label .. T(" 가격을 ") .. n .. T(" 코인으로 바꿀까요?"), function()
					app.send("Admin", "price", item.id, n, rev)
				end)
			else
				app.toast(T("1~99,999 사이의 코인 가격을 입력하세요."))
			end
		end)
	elseif item.pass then
		local pass = app.passIds[item.pass]
		local caption = if pass then T("패스 ID   ") .. tostring(pass) else T("패스가 연결되지 않았어요.")
		UI.text(s, caption, 7, 191, w, 28, 15, nil, true)
		UI.text(
			s,
			T("Robux 가격과 실제 판매는 Creator Dashboard에서 관리합니다."),
			7,
			221,
			w,
			27,
			13,
			UI.muted,
			true
		)
	else
		UI.text(s, item.hint, 7, 195, w, 48, 15, UI.muted, true)
	end
	UI.box(s, 6, 257, w, 2, UI.faint)
	UI.text(s, T("계정에 지급하기  ·  받은 사람의 것으로 저장돼요"), 7, 268, w, 30, 16, nil, true)
	-- Everyone here is one tap away. A name or a number can still be typed for someone who is not.
	local me = Players.LocalPlayer
	local people = Players:GetPlayers()
	table.sort(people, function(a, b)
		if (a == me) ~= (b == me) then
			return a == me
		end
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	local line = UI.scroll(s, 6, 300, w, 56, 0)
	line.ScrollingDirection = Enum.ScrollingDirection.X
	line.CanvasSize = UDim2.fromOffset(#people * 126 + 4, 0)
	local target = field(s, 6, 364, w, T("Roblox 이름 또는 UserId"), app.adminTarget or "@" .. me.Name)
	local chips: { [string]: TextButton } = {}
	local function mark()
		app.adminTarget = target.Text
		for name, chip in pairs(chips) do
			local on = string.lower(target.Text) == name
			chip.BackgroundColor3 = if on then UI.gold else UI.white
			UI.selected(chip, on)
		end
	end
	for i, person in ipairs(people) do
		local caption = if person == me then T("나") else person.DisplayName
		chips["@" .. string.lower(person.Name)] = UI.button(
			line,
			caption,
			(i - 1) * 126 + 4,
			5,
			120,
			44,
			UI.white,
			function()
				target.Text = "@" .. person.Name
			end
		)
	end
	target:GetPropertyChangedSignal("Text"):Connect(mark)
	mark()
	for i, action in ipairs({ "grant", "revoke" }) do
		local caption = if i == 1 then T("지급") else T("지급 회수")
		UI.button(
			s,
			caption,
			6 + (i - 1) * (w / 2 + 4),
			420,
			w / 2 - 4,
			46,
			if i == 1 then UI.mint else UI.coral,
			function()
				local text = string.gsub(target.Text, "%s", "")
				-- A name made of digits still works with @ in front.
				local id = if string.match(text, "^%-?%d+$") then tonumber(text) else nil
				if text == "" or id == 0 then
					app.toast(T("받을 사람을 고르거나 이름을 적어 주세요."))
					return
				end
				local label = if id then "#" .. text else text
				app.confirm(string.format("%s · %s %s", label, item.label, caption), function()
					app.send("Admin", action, item.id, id or text)
				end)
			end
		)
	end
	UI.text(s, T("회수해도 패스, 코인 구매, 업적 보상은 유지됩니다."), 6, 474, w, 32, 13, UI.muted)
end

local function inbox(app: any, panel: Frame, w: number, h: number)
	local group = app.inbox
	local n = if group then #group.rows else 0
	local s = UI.scroll(panel, 9, 123, w - 18, h - 133, math.max(100, 78 * n + 64))
	if n == 0 then
		UI.text(
			s,
			if group
				then T("이 페이지에 대기 중인 신고가 없어요.")
				else T("신고 목록을 확인하고 있어요."),
			5,
			3,
			w - 34,
			50,
			15,
			UI.muted
		)
	else
		for i, row in ipairs(group.rows) do
			local record = row.reports[1]
			local y = 4 + (i - 1) * 78
			local text = T(Config.Reasons[record.reason] or "")
				.. T("  ·  영역 ")
				.. record.slot
				.. "  ·  "
				.. #row.reports
				.. T("건")
			UI.text(s, text, 5, y + 4, w - 136, 26, 15, nil, true)
			UI.text(
				s,
				"#" .. tostring(record.target) .. "   /   " .. string.sub(row.id, 1, 8),
				5,
				y + 30,
				w - 136,
				24,
				13,
				UI.muted,
				true
			)
			UI.button(s, T("검토"), w - 120, y + 6, 89, 44, UI.paper, function()
				app.confirm(T("신고된 그림을 열까요?"), function()
					app.send("Admin", "evidence", row.id)
				end)
			end, "report")
		end
	end
	if group and group.more then
		UI.button(s, T("다음 페이지"), 6, math.max(50, n * 78) + 4, w - 36, 45, UI.sky, function()
			app.send("Admin", "inbox", "", true)
		end)
	end
end

function Admin.mount(app: any): any
	if not app.profile.admin then
		return nil
	end
	local panel, w, h = UI.modal(app, T("관리자 모드"), 552, 655, function()
		if app.adminItem then
			app.adminItem = nil
			app.render()
		else
			leave(app)
		end
	end)
	if not app.catalog then
		UI.text(panel, T("불러오는 중"), 10, 76, w - 20, 46, 15)
		return nil
	end
	if app.adminItem then
		details(app, panel, w, h)
		return nil
	end
	local pitch = (w - 22) / 4
	for place, tab in
		ipairs({
			{ 4, T("입어보기") },
			{ 1, T("상품 관리") },
			{ 2, T("변경 기록") },
			{ 3, T("신고 검토") },
		} :: { { any } })
	do
		local i = tab[1]
		UI.button(
			panel,
			tab[2],
			13 + (place - 1) * pitch,
			68,
			pitch - 6,
			44,
			if app.adminTab == i then UI.gold else UI.white,
			function()
				app.adminTab = i
				if i == 3 then
					app.inbox = nil
					app.send("Admin", "inbox", "", false)
				end
				app.render()
			end
		)
	end
	if app.adminTab == 4 then
		return closet(app, panel, w, h)
	elseif app.adminTab == 3 then
		inbox(app, panel, w, h)
	elseif app.adminTab == 2 then
		local audit = app.catalog.audit
		local s = UI.scroll(panel, 8, 124, w - 16, h - 138, #audit * 61 + 50)
		UI.text(
			s,
			T("최근 상점 변경 100건  ·  개별 지급은 사용자별 기록"),
			5,
			0,
			w - 28,
			29,
			13,
			UI.muted,
			true
		)
		for i = #audit, 1, -1 do
			local event = audit[i]
			local y = 32 + (#audit - i) * 61
			local label = Catalog.byId[event.item].label
			local action = if event.action == "price"
				then tostring(event.value) .. T(" 코인")
				elseif event.value then T("진열")
				else T("숨김")
			UI.text(s, label .. "  ·  " .. action, 7, y, w - 35, 26, 16, UI.ink, true)
			local time = DateTime.fromUnixTimestamp(event.at):FormatLocalTime("YYYY.MM.DD HH:mm", "ko-kr")
			UI.text(s, time .. "  ·  #" .. tostring(event.actor), 7, y + 27, w - 35, 20, 13, UI.muted, true)
		end
	else
		local list = UI.scroll(panel, 9, 124, w - 18, h - 138, #Catalog.items * 62 + 10)
		for i, item in ipairs(Catalog.items) do
			local y = 4 + (i - 1) * 62
			local row = UI.button(list, "", 5, y, w - 35, 54, UI.white, function()
				app.adminItem = item.id
				app.render()
			end)
			UI.box(row, 10, 12, 30, 30, Color3.fromHex(item.tint), 7)
			UI.text(row, item.label, 49, 1, w - 172, 52, 16, nil, true)
			UI.text(
				row,
				if visible(app, item) then T("진열  ›") else T("숨김  ›"),
				w - 116,
				1,
				70,
				52,
				14,
				UI.muted
			)
		end
	end
	return nil
end

return Admin
