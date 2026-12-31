--!strict
local T = require(script.Parent.Locale).text
local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Topics = require(script.Parent.Locale).topics
local Config = require(Shared.Config)
local Layout = require(Shared.LobbyLayout)
local Renderer = require(script.Parent.CanvasRenderer)
local Viewer = require(script.Parent.ArtworkViewer)
local Flags = require(Shared.Flags)
local Collection = {}
local pieces = { UI.coral, UI.gold, UI.mint, UI.lilac }

function Collection.works(app: any): any
	local works = app.profile.works
	local panel, w, h = UI.modal(
		app,
		string.format(T("내 작품  ·  %d/%d"), #works, Config.MaxSaved),
		1240,
		810,
		app.close,
		UI.lilac,
		if app.w > app.h then 310 else 510
	)
	if #works == 0 then
		local size = math.min(158, (h - 156) * 0.6)
		local top = (h - size) / 2
		UI.mark(panel, "cat", (w - size) / 2, top, size)
		UI.text(
			panel,
			T("완성 화면에서 ‘내 작품에 저장’을 눌러 보세요."),
			12,
			top + size + 8,
			w - 24,
			40,
			18,
			UI.muted
		)
		return nil
	end
	local r = Layout.gallery(w, h)
	local frame = UI.box(panel, 12, 70, r.width, r.height, UI.ink, 16)
	frame.Name = "PrivatePreview"
	-- Small landscape screens keep the title and details in the header.
	local pictureH = r.height - (if r.compact then 20 else 70)
	local screen = UI.box(frame, 10, 10, r.width - 20, pictureH, UI.ink2, 11)
	local title = if r.compact
		then UI.text(panel, "", 245, 5, w - 430, 46, 19)
		else UI.text(frame, "", 14, r.height - 56, r.width - 134, 48, 19, UI.white, true)
	UI.wrap(title, 19)
	local scroll = UI.scroll(panel, r.listX, r.listY, r.listW, r.listH, #works * 79 + 6)
	local rows: { TextButton } = {}
	local selected, version = 1, 0
	local ready: any = nil
	local function message(label: string)
		screen:ClearAllChildren()
		UI.text(screen, label, 6, 0, r.width - 32, pictureH, 17, UI.white)
	end
	local function choose(index: number)
		selected = index
		local art = works[index]
		app.workId = art.id
		title.AutoLocalize = false
		title.Text = Topics[art.topicId]
		version += 1
		local current = version
		ready = nil
		for i, row in ipairs(rows) do
			row.BackgroundColor3 = if i == index then UI.mint else UI.white
			UI.selected(row, i == index)
		end
		if app.hidden[art.id] then
			message(T("숨긴 작품"))
			return
		end
		message(T("그림을 불러오는 중…"))
		-- Only ask for the selected picture. Coalesce fast taps within the
		-- existing two requests per second allowance, across page rebuilds.
		task.delay(math.max(0.06, (app.lastArtwork or -1) + 0.52 - os.clock()), function()
			if not frame.Parent or current ~= version then
				return
			end
			app.lastArtwork = os.clock()
			app.send("OpenArtwork", art.id)
			task.delay(6, function()
				if frame.Parent and current == version and not ready then
					message(T("작품을 불러올 수 없어요."))
				end
			end)
		end)
	end
	local function preview(art: any)
		if art.id ~= works[selected].id or art.review or app.hidden[art.id] or not frame.Parent then
			return
		end
		ready = art
		screen:ClearAllChildren()
		local legacy = buffer.len(art.pixels) == 16384
		local width = if legacy then 128 else 256
		local height = if legacy or art.mode == 2 then 128 else 256
		local scale = math.min((r.width - 30) / width, (pictureH - 8) / height)
		local pw, ph = math.floor(width * scale), math.floor(height * scale)
		local paper = UI.box(screen, (r.width - 20 - pw) / 2, (pictureH - ph) / 2, pw, ph, UI.white)
		paper.Name = "Original"
		local image = Renderer.new(paper, width, height, app.settings.fallback)
		image.write(art.pixels)
		Viewer.bind(app, app.root, paper, image.label, nil, pw, ph)
	end
	UI.button(
		if r.compact then panel else frame,
		T("상세 보기"),
		if r.compact then w - 176 else r.width - 117,
		if r.compact then 6 else r.height - 53,
		106,
		43,
		UI.gold,
		function()
			if ready and not app.hidden[ready.id] then
				app.art = ready
				app.open("art")
			elseif not ready then
				choose(selected)
			end
		end
	)
	local initial = 1
	for i, art in ipairs(works) do
		local y = 4 + (i - 1) * 79
		local width = r.listW - 72
		if art.id == app.workId then
			initial = i
		end
		local row = UI.button(scroll, "", 4, y, width, 67, UI.white, function()
			choose(i)
		end)
		row.Name = "Work"
		rows[i] = row
		local left = 8
		if width >= 187 then
			local badge = UI.box(row, 9, 12, 38, 38, UI.ink, 9)
			for slot = 1, art.mode do
				local x, top = (slot - 1) % 2 * 17, math.floor((slot - 1) / 2) * 17
				UI.box(badge, 3 + x, 3 + top, 15, if art.mode == 2 then 32 else 15, pieces[slot], 4)
			end
			left = 55
		end
		UI.wrap(UI.text(row, Topics[art.topicId], left, 3, width - left - 6, 31, 17, nil, true), 17).AutoLocalize =
			false
		local date = DateTime.fromUnixTimestamp(art.created)
			:FormatLocalTime(if width < 187 then "MM.DD" else "YY.MM.DD  HH:mm", "ko-kr")
		local detail = if art.quizBonus
			then T("퀴즈 채택  +") .. art.quizBonus .. T("코인")
			elseif art.shared then T("퀴즈 출품 동의")
			else art.mode .. T("인  ·  ") .. date
		UI.text(
			row,
			detail,
			left,
			35,
			width - left - 6,
			22,
			13,
			if art.quizBonus then Color3.fromHex("00614C") else UI.ink2,
			true
		)
		UI.button(scroll, T("삭제"), width + 12, y + 9, 47, 46, UI.paper, function()
			app.confirm("‘" .. Topics[art.topicId] .. T("’ 작품을 삭제할까요?"), function()
				app.send("DeleteArtwork", art.id)
			end)
		end)
	end
	choose(initial)
	scroll.CanvasPosition = Vector2.new(0, math.max(0, 79 * initial + 6 - r.listH))
	UI.text(
		panel,
		if r.compact
			then (if app.profile.memory then T("Studio 임시 보관") else T("그림을 눌러 확대"))
			elseif app.profile.memory then T("Studio 테스트 중 · 서버가 종료되면 초기화됩니다.")
			else T("상세 보기에서 퀴즈에 출품할 수 있어요. 기본은 비공개예요."),
		if r.compact then r.listX else 8,
		h - 30,
		if r.compact then r.listW else w - 16,
		26,
		13,
		UI.muted
	)
	return { preview = preview }
end

function Collection.settings(app: any)
	local panel, w, h = UI.modal(app, T("설정"), 460, 560, app.close)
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
			if on then T("켜짐") else T("꺼짐"),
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
	toggle(6, T("배경음악"), "music")
	toggle(61, T("효과음"), "sound")
	toggle(116, T("애니메이션 줄이기"), "reduce")
	toggle(171, T("대체 표시 모드"), "fallback")
	local flag = Flags.emoji(app.profile.flag)
	local row = UI.box(s, 6, 224, w - 35, 50, UI.white, 14)
	UI.outline(row, 1.5, UI.faint)
	UI.text(row, T("이름 옆 국기"), 14, 0, w - 185, 50, 18, nil, true)
	if flag then
		UI.text(row, flag, w - 169, 3, 38, 44, 26)
	end
	UI.button(row, if flag then T("바꾸기") else T("고르기"), w - 125, 3, 86, 44, UI.gold, function()
		app.open("flags")
	end)
	if admin then
		UI.button(s, T("관리자 모드"), 6, 281, (w - 45) / 2, 46, UI.gold, function()
			app.open("admin")
		end, "settings")
		UI.button(s, T("퀴즈 심사"), 16 + (w - 45) / 2, 281, (w - 45) / 2, 46, UI.lilac, function()
			app.open("quizReview")
		end, "quiz")
	end
	UI.text(s, T("게임 내 차단  ·  ") .. #blocked, 9, base - 45, w - 43, 38, 16, UI.muted, true)
	if #blocked == 0 then
		UI.text(s, T("차단한 사용자가 없어요."), 6, base, w - 34, 40, 14, UI.muted)
	end
	for i, id in ipairs(blocked) do
		local y = base + (i - 1) * 52
		UI.text(s, "UserId " .. id, 8, y, w - 135, 44, 15, nil, true)
		UI.button(s, T("해제"), w - 115, y, 86, 44, UI.white, function()
			app.send("Block", "", tonumber(id), false)
		end)
	end
end

-- Every flag is the player's own pick. Nothing is preselected from where they connect.
function Collection.flags(app: any)
	local function back()
		app.open("settings")
	end
	local panel, w, h = UI.modal(app, T("이름 옆 국기"), 620, 620, back)
	local note = T("고른 국기는 모두에게 보여요. 안 달아도 괜찮아요.")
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
	add(1, "", T("안 달기"))
	for i, country in ipairs(Flags.countries) do
		add(i + 1, country.code, T(country.name))
	end
end

return Collection
