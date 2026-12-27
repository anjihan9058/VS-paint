--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Catalog = require(Shared.Catalog)
local UI = require(script.Parent.UI)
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
	input.Font = Enum.Font.GothamBold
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

local function details(app: any, parent: Frame, width: number, height: number)
	local item = Catalog.byId[app.adminItem]
	local s = UI.scroll(parent, 8, 68, width - 16, height - 78, 413)
	local w = width - 34
	local banner = UI.box(s, 6, 3, w, 64, Color3.fromHex(item.tint), 12)
	UI.text(banner, Catalog.names[item.kind] .. "   /   " .. item.label, 9, 0, w - 18, 38, 19, UI.ink, true)
	UI.text(banner, item.hint, 10, 34, w - 19, 23, 14, UI.ink2, true)
	local listed = visible(app, item)
	local rev = app.catalog.revision
	UI.button(
		s,
		if listed then "진열 중  ·  상점에서 숨기기" else "숨김  ·  다시 진열하기",
		6,
		80,
		w,
		46,
		if listed then UI.mint else UI.white,
		function()
			app.send("Admin", "list", item.id, not listed, rev)
		end
	)
	if item.cost then
		local input = field(s, 6, 139, w - 114, "코인", tostring(app.catalog.prices[item.id] or item.cost))
		UI.button(s, "가격 저장", w - 97, 139, 103, 46, UI.gold, function()
			local n = tonumber(input.Text)
			if n and n % 1 == 0 and n >= 1 and n <= 99999 then
				app.confirm(item.label .. " 가격을 " .. n .. " 코인으로 바꿀까요?", function()
					app.send("Admin", "price", item.id, n, rev)
				end)
			else
				app.toast("1~99,999 사이의 코인 가격을 입력하세요.")
			end
		end)
	elseif item.pass then
		local pass = app.passIds[item.pass]
		local caption = if pass then "패스 ID   " .. tostring(pass) else "패스가 연결되지 않았어요."
		UI.text(s, caption, 7, 134, w, 28, 15, nil, true)
		UI.text(
			s,
			"Robux 가격과 실제 판매는 Creator Dashboard에서 관리합니다.",
			7,
			164,
			w,
			27,
			13,
			UI.muted,
			true
		)
	else
		UI.text(s, item.hint, 7, 138, w, 48, 15, UI.muted, true)
	end
	UI.box(s, 6, 200, w, 2, UI.faint)
	if item.kind == "tools" then
		UI.text(s, "도구 권한은 Roblox 소유권을 확인해 적용해요.", 7, 214, w - 6, 48, 14, UI.muted)
		return
	end
	UI.text(s, "관리자 지급 내역 변경", 7, 211, w, 30, 16, nil, true)
	local userId = field(s, 6, 249, w, "대상 Roblox UserId")
	for i, action in ipairs({ "grant", "revoke" }) do
		local caption = if i == 1 then "지급" else "지급 회수"
		UI.button(
			s,
			caption,
			6 + (i - 1) * (w / 2 + 4),
			307,
			w / 2 - 4,
			46,
			if i == 1 then UI.mint else UI.coral,
			function()
				local target = tonumber(userId.Text)
				if not target or target == 0 or target % 1 ~= 0 then
					app.toast("숫자 UserId를 확인해 주세요.")
					return
				end
				app.confirm(string.format("#%s · %s %s", tostring(target), item.label, caption), function()
					app.send("Admin", action, item.id, target)
				end)
			end
		)
	end
	UI.text(s, "회수해도 패스, 코인 구매, 업적 보상은 유지됩니다.", 6, 364, w, 32, 13, UI.muted)
end

local function inbox(app: any, panel: Frame, w: number, h: number)
	local group = app.inbox
	local n = if group then #group.rows else 0
	local s = UI.scroll(panel, 9, 123, w - 18, h - 133, math.max(100, 78 * n + 64))
	if n == 0 then
		UI.text(
			s,
			if group
				then "이 페이지에 대기 중인 신고가 없어요."
				else "신고 목록을 확인하고 있어요.",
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
			local text = Config.Reasons[record.reason]
				.. "  ·  영역 "
				.. record.slot
				.. "  ·  "
				.. #row.reports
				.. "건"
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
			UI.button(s, "검토", w - 120, y + 6, 89, 44, UI.paper, function()
				app.confirm("신고된 그림을 열까요?", function()
					app.send("Admin", "evidence", row.id)
				end)
			end, "report")
		end
	end
	if group and group.more then
		UI.button(s, "다음 페이지", 6, math.max(50, n * 78) + 4, w - 36, 45, UI.sky, function()
			app.send("Admin", "inbox", "", true)
		end)
	end
end

function Admin.mount(app: any)
	if not app.profile.admin then
		return
	end
	local panel, w, h = UI.modal(app, "관리자 모드", 552, 655, function()
		if app.adminItem then
			app.adminItem = nil
			app.render()
		else
			app.close()
		end
	end)
	if not app.catalog then
		UI.text(panel, "불러오는 중", 10, 76, w - 20, 46, 15)
		return
	end
	if app.adminItem then
		details(app, panel, w, h)
		return
	end
	local pitch = (w - 22) / 3
	for i, title in ipairs({ "상품 관리", "변경 기록", "신고 검토" }) do
		UI.button(
			panel,
			title,
			13 + (i - 1) * pitch,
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
	if app.adminTab == 3 then
		inbox(app, panel, w, h)
	elseif app.adminTab == 2 then
		local audit = app.catalog.audit
		local s = UI.scroll(panel, 8, 124, w - 16, h - 138, #audit * 61 + 50)
		UI.text(
			s,
			"최근 상점 변경 100건  ·  개별 지급은 사용자별 기록",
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
				then tostring(event.value) .. " 코인"
				elseif event.value then "진열"
				else "숨김"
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
			UI.text(row, if visible(app, item) then "진열  ›" else "숨김  ›", w - 116, 1, 70, 52, 14, UI.muted)
		end
	end
end

return Admin
