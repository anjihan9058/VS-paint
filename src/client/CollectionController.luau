--!strict
local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(Shared.Topics)
local Flags = require(Shared.Flags)
local Collection = {}
local pieces = { UI.coral, UI.gold, UI.mint, UI.lilac }

function Collection.works(app: any)
	local works = app.profile.works
	local panel, w, h = UI.modal(app, string.format("내 작품  ·  %d/20", #works), 520, 620, app.close)
	if #works == 0 then
		UI.mark(panel, "cat", (w - 100) / 2, (h - 120) / 2, 100)
		UI.text(panel, "완성한 그림을 이곳에 모아 보세요.", 12, h / 2 + 24, w - 24, 46, 16, UI.muted)
		return
	end
	local s = UI.scroll(panel, 9, 68, w - 18, h - 98, #works * 75 + 8)
	for i, art in ipairs(works) do
		local y = 4 + (i - 1) * 75
		local button = UI.button(s, "", 4, y, w - 88, 64, UI.white, function()
			app.send("OpenArtwork", art.id)
		end)
		-- Coloured pieces show at a glance how many people shared the picture.
		local badge = UI.box(button, 11, 10, 40, 40, UI.ink, 9)
		local tall = if art.mode == 2 then 34 else 16
		for slot = 1, art.mode do
			local left, top = (slot - 1) % 2 * 18, math.floor((slot - 1) / 2) * 18
			UI.box(badge, 3 + left, 3 + top, 16, tall, pieces[slot], 4)
		end
		UI.text(button, Topics[art.topicId] .. "  ·  " .. art.mode .. "인", 62, 5, w - 161, 28, 19, nil, true)
		local date = DateTime.fromUnixTimestamp(art.created):FormatLocalTime("YYYY.MM.DD  HH:mm", "ko-kr")
		UI.text(button, date, 62, 33, w - 161, 20, 13, UI.muted, true)
		UI.button(s, "삭제", w - 76, y + 9, 50, 46, UI.paper, function()
			app.confirm("이 작품을 삭제할까요?", function()
				app.send("DeleteArtwork", art.id)
			end)
		end)
	end
	UI.text(
		panel,
		if app.profile.memory
			then "Studio 테스트 중 · 서버가 종료되면 초기화됩니다."
			else "내 작품은 본인만 볼 수 있어요.",
		8,
		h - 30,
		w - 16,
		26,
		13,
		UI.muted
	)
end

function Collection.settings(app: any)
	local panel, w, h = UI.modal(app, "설정", 460, 560, app.close)
	local blocked = {}
	for id in pairs(app.profile.blocked) do
		table.insert(blocked, id)
	end
	table.sort(blocked)
	local admin = app.profile.admin
	local base = if admin then 386 else 330
	local s = UI.scroll(panel, 8, 66, w - 16, h - 75, base + math.max(1, #blocked) * 52)
	local function toggle(y: number, text: string, key: string)
		local on = app.settings[key]
		local row = UI.box(s, 6, y - 2, w - 35, 50, UI.white, 14)
		UI.outline(row, 1.5, UI.faint)
		UI.text(row, text, 14, 0, w - 150, 50, 18, nil, true)
		UI.button(
			row,
			if on then "켜짐" else "꺼짐",
			w - 125,
			3,
			86,
			44,
			if on then UI.mint else UI.white,
			function()
				app.settings[key] = not app.settings[key]
				app.render()
			end
		)
	end
	toggle(6, "배경음악", "music")
	toggle(61, "효과음", "sound")
	toggle(116, "애니메이션 줄이기", "reduce")
	toggle(171, "대체 표시 모드", "fallback")
	local flag = Flags.emoji(app.profile.flag)
	local row = UI.box(s, 6, 224, w - 35, 50, UI.white, 14)
	UI.outline(row, 1.5, UI.faint)
	UI.text(row, "이름 옆 국기", 14, 0, w - 185, 50, 18, nil, true)
	if flag then
		UI.text(row, flag, w - 169, 3, 38, 44, 26)
	end
	UI.button(row, if flag then "바꾸기" else "고르기", w - 125, 3, 86, 44, UI.gold, function()
		app.open("flags")
	end)
	if admin then
		UI.button(s, "관리자 모드", 6, 281, w - 35, 46, UI.gold, function()
			app.open("admin")
		end, "settings")
	end
	UI.text(s, "게임 내 차단  ·  " .. #blocked, 9, base - 45, w - 43, 38, 16, UI.muted, true)
	if #blocked == 0 then
		UI.text(s, "차단한 사용자가 없어요.", 6, base, w - 34, 40, 14, UI.muted)
	end
	for i, id in ipairs(blocked) do
		local y = base + (i - 1) * 52
		UI.text(s, "UserId " .. id, 8, y, w - 135, 44, 15, nil, true)
		UI.button(s, "해제", w - 115, y, 86, 44, UI.white, function()
			app.send("Block", "", tonumber(id), false)
		end)
	end
end

-- Every flag is the player's own pick. Nothing is preselected from where they connect.
function Collection.flags(app: any)
	local function back()
		app.open("settings")
	end
	local panel, w, h = UI.modal(app, "이름 옆 국기", 620, 620, back)
	local note = "고른 국기는 모두에게 보여요. 안 달아도 괜찮아요."
	UI.text(panel, note, 14, 64, w - 28, 24, 14, UI.muted)
	local columns = math.max(2, math.floor((w - 24) / 145))
	local cell = math.floor((w - 28) / columns)
	local rows = math.ceil((#Flags.countries + 1) / columns)
	local s = UI.scroll(panel, 9, 92, w - 18, h - 102, rows * 54 + 6)
	local current = app.profile.flag or ""
	local function add(index: number, code: string, label: string)
		local column, line = (index - 1) % columns, math.floor((index - 1) / columns)
		-- Plain cells keep a list of about 240 light on phones.
		local button = Instance.new("TextButton")
		button.Name = if code == "" then "None" else code
		button.Text = ""
		button.BorderSizePixel = 0
		button.BackgroundColor3 = if code == current then UI.gold else UI.white
		UI.place(button, column * cell + 3, line * 54 + 3, cell - 6, 48)
		UI.corner(button, 12)
		UI.outline(button, if code == current then 2.5 else 1.5, if code == current then UI.ink else UI.faint)
		local flag = Flags.emoji(code)
		if flag then
			UI.text(button, flag, 4, 0, 36, 48, 25)
		end
		local left = if flag then 42 else 6
		UI.text(button, label, left, 0, cell - 12 - left, 48, 14, nil, flag ~= nil)
		button.Parent = s
		button.Activated:Connect(function()
			if code ~= current then
				app.send("Flag", code)
			end
			back()
		end)
	end
	add(1, "", "안 달기")
	for i, country in ipairs(Flags.countries) do
		add(i + 1, country.code, country.name)
	end
end

return Collection
