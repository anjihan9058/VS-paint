--!strict
local T = require(script.Parent.Locale).text
-- Fills the two ranking boards in the Hall of Fame. Names, faces and counts only, never drawings.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UI = require(script.Parent.UI)
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Config)
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Catalog)
local Plate = require(script.Parent.PlateController)
local Hall = {}

local medals = {
	{ back = Color3.fromHex("FFC83D"), row = Color3.fromHex("FFEBAE") },
	{ back = Color3.fromHex("CBD5E6"), row = Color3.fromHex("EEF2F8") },
	{ back = Color3.fromHex("E3A06B"), row = Color3.fromHex("FBE3CF") },
}
local notes = {
	week = T("월요일 0시 초기화  ·  1위 보상은 황금 붓과 왕관 칭호 2종"),
	all = T("TOP 10 보상  ·  황금 거장 의상, 빛의 고리, 명예의 전당 칭호"),
}

local function draw(root: Frame, id: string, rows: { any }, sample: boolean)
	root:ClearAllChildren()
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	local foot = 54
	local tall = math.floor((h - foot - 14) / 10)
	if #rows == 0 then
		UI.mark(root, "trophy", w / 2 - 70, h * 0.2, 140, UI.gold)
		UI.text(root, T("아직 비어 있어요"), 20, h * 0.5, w - 40, 60, 50)
		UI.text(
			root,
			T("그림을 완성하고 추천을 받으면 여기에 올라와요."),
			20,
			h * 0.62,
			w - 40,
			46,
			28,
			UI.muted
		)
	end
	for i, row in ipairs(rows) do
		local y = 10 + (i - 1) * tall
		local medal = medals[i]
		local mine = row.id == Players.LocalPlayer.UserId
		local line = UI.box(root, 14, y, w - 28, tall - 7, if medal then medal.row else UI.white, 14)
		if mine then
			UI.outline(line, 4, UI.coral)
		end
		local size = tall - 13
		local badge = UI.box(line, 6, 3, size, size, if medal then medal.back else UI.warm, size / 2)
		UI.text(badge, tostring(i), 0, 0, size, size, 30)
		local left = size + 18
		if row.id > 0 then
			UI.portrait(line, row.id, left, 3, size)
		else
			UI.mark(
				UI.box(line, left, 3, size, size, UI.lilac, size / 2),
				"star",
				size * 0.24,
				size * 0.24,
				size * 0.52
			)
		end
		left += size + 16
		UI.text(line, row.name, left, 0, w - 28 - left - 174, tall - 7, 32, nil, true)
		local pill = UI.box(line, w - 28 - 164, 6, 154, tall - 19, UI.ink, (tall - 19) / 2)
		UI.mark(pill, "thumb", 16, (tall - 19 - 25) / 2, 25, UI.gold)
		UI.text(pill, tostring(row.value), 48, 0, 96, tall - 19, 28, UI.white)
	end
	local note = if sample then T("Studio 예시 순위예요. 실제 기록이 쌓이면 바뀌어요.") else notes[id]
	UI.text(root, note, 16, h - foot, w - 32, foot - 6, 25, UI.muted)
end

function Hall.mount(app: any): any
	local split = app.w >= 780 or (app.w >= 520 and app.w > app.h)
	local panel, w, h = UI.modal(
		app,
		T("명예의 전당"),
		if split then 950 else 610,
		720,
		app.close,
		UI.gold,
		if split then 330 else 510
	)
	local successes = app.profile.stats.challenges or 0
	local first = Catalog.byId.challenge5
	local item = if successes < (first.goal or 1) then first else Catalog.byId.challenge25
	local target = item.goal or 1
	local wideHeader = w >= 440
	local progressW = if wideHeader then 184 else w - 28
	local extra = if wideHeader then 0 else 54
	local progress = UI.button(
		panel,
		"",
		if wideHeader then w - 250 else 14,
		if wideHeader then 6 else 70,
		progressW,
		44,
		UI.ink,
		function()
			app.open("shop", item.id)
		end
	)
	progress.Name = "ChallengeTitle"
	UI.mark(progress, "star", 10, 9, 20, UI.gold)
	UI.text(
		progress,
		item.label .. "  " .. math.min(successes, target) .. "/" .. target,
		36,
		2,
		progressW - 44,
		24,
		15,
		UI.white
	)
	local track = UI.box(progress, 36, 29, progressW - 48, 5, UI.ink2, 3)
	UI.box(track, 0, 0, (progressW - 48) * math.min(1, successes / target), 5, UI.mint, 3).Visible = successes > 0
	local side = if split then math.floor(w * 0.43) else w
	local weekly = app.board ~= "all"
	local packet = app.hall
	local rows = if not packet then {} elseif weekly then packet.week else packet.all
	local sample = packet and packet.sample
	local score = app.profile.stats.likes or 0
	if weekly then
		score = if packet and packet.weekId and packet.weekId > app.profile.weekId then 0 else app.profile.weekly
	end
	local rank = nil
	for i, row in ipairs(rows) do
		if not sample and row.id == Players.LocalPlayer.UserId then
			rank = i
		end
	end
	local tabW = (side - 46) / 3
	for i, title in ipairs({ T("이번 주"), T("역대 누적") }) do
		local selected = (i == 1) == weekly
		UI.button(
			panel,
			title,
			13 + (i - 1) * (tabW + 10),
			70 + extra,
			tabW,
			44,
			if selected then UI.ink else UI.white,
			function()
				app.board = if i == 1 then "week" else "all"
				app.render()
			end,
			if i == 1 then "star" else "trophy"
		)
	end
	UI.button(panel, T("그림"), 13 + 2 * (tabW + 10), 70 + extra, tabW, 44, UI.lilac, function()
		app.piece = nil
		app.open("piece")
	end, "works")
	local personal = if rank
		then T("내 순위 ") .. rank .. (if require(script.Parent.Locale).code == "ko" then "위" else "")
		else T("내 추천 ") .. score .. T("개")
	local goal = if rank
		then T("추천 ") .. score .. T("개")
		elseif sample then T("Studio 예시 순위")
		elseif not packet or not packet.weekId then T("집계 중")
		elseif #rows < Config.BoardSize then (if score > 0
			then T("순위 갱신 중")
			else T("첫 추천으로 진입"))
		else T("10위 ") .. rows[Config.BoardSize].value .. T("개")
	local mine = UI.box(panel, 12, 122 + extra, side - 24, 32, UI.mint, 12)
	UI.text(mine, personal .. "   ·   " .. goal, 4, 0, side - 32, 32, 16)
	local rowH = 49
	local listTop = if split then 66 else 159 + extra
	local offset = if split then 0 else 178
	local listX = if split then side else 8
	local listW = w - listX - 8
	local scroll = UI.scroll(panel, listX, listTop, listW, h - listTop - 8, offset + rowH * math.max(1, #rows) + 8)
	local info = if split then UI.scroll(panel, 8, 158, side - 16, h - 166, 229) else scroll
	local infoW = side - 32
	local prize = UI.box(info, 6, 4, infoW, 118, UI.ink, 14)
	prize.Name = "HallRewards"
	local itemId = if weekly then "legendTitle" else "hallTitle"
	local showW = math.floor(infoW * 0.53)
	local crest = UI.button(prize, "", 6, 6, showW, 102, UI.ink2, function()
		app.open("shop", itemId)
	end)
	local shine = Plate.tile(crest, Catalog.byId[itemId], 0, 0, showW, 96, app.settings.reduce)
	local x, room = showW + 14, infoW - showW - 21
	UI.text(prize, if weekly then T("주간 1위") else T("역대 TOP 10"), x, 4, room, 23, 16, UI.gold)
	local prizes = if weekly then { "champion", "goldBrush" } else { "master", "haloAura" }
	for i, id in ipairs(prizes) do
		UI.button(
			prize,
			Catalog.byId[id].label,
			x,
			28 + (i - 1) * 42,
			room,
			37,
			if weekly then UI.gold else UI.sky,
			function()
				app.open("shop", id)
			end
		)
	end
	UI.text(
		info,
		T("눌러서 미리 보기  ·  순위를 유지하면 착용 가능"),
		6,
		126,
		infoW,
		22,
		14,
		UI.ink2
	)
	UI.text(
		info,
		T("같은 작가에게 하루 ") .. Config.LikesPerPair .. T("표까지  ·  봇 제외"),
		6,
		149,
		infoW,
		22,
		14,
		UI.muted
	)
	if split then
		UI.text(
			info,
			if weekly
				then T("월요일 0시 초기화 (한국 시간)")
				else T("지금까지 받은 추천을 모두 합쳐요."),
			6,
			175,
			infoW,
			22,
			14,
			UI.muted
		)
		UI.text(
			info,
			T("내 도전 성공  ") .. (app.profile.stats.challenges or 0) .. T("회"),
			6,
			199,
			infoW,
			20,
			14,
			UI.ink2
		)
	end
	if #rows == 0 then
		UI.text(scroll, T("첫 번째 주인공이 되어 보세요!"), 4, offset + 8, listW - 12, 24, 16)
	end
	local lineW = listW - 16
	for i, row in ipairs(rows) do
		local medal = medals[i]
		local line =
			UI.box(scroll, 6, offset + 4 + (i - 1) * rowH, lineW, 42, if medal then medal.row else UI.white, 12)
		if rank == i then
			UI.outline(line, 2, UI.coral)
		end
		local badge = UI.box(line, 6, 5, 32, 32, if medal then medal.back else UI.warm, 16)
		UI.text(badge, tostring(i), 0, 0, 32, 32, 18)
		if row.id > 0 then
			UI.portrait(line, row.id, 44, 4, 34)
		else
			UI.mark(line, "star", 49, 9, 24)
		end
		UI.text(line, row.name, 86, 0, lineW - 166, 42, 17, nil, true)
		UI.mark(line, "thumb", lineW - 75, 12, 18)
		UI.text(line, tostring(row.value), lineW - 56, 0, 51, 42, 17)
	end
	return {
		tick = function()
			if not app.settings.reduce then
				shine(os.clock())
			end
		end,
	}
end

function Hall.start(app: any, gui: Instance)
	local screens: { [Instance]: Frame } = {}
	local function refresh()
		local packet = app.hall or { week = {}, all = {}, sample = false }
		for sheet, root in pairs(screens) do
			local id = tostring(sheet:GetAttribute("Board"))
			draw(root, id, packet[id] or {}, packet.sample == true)
		end
	end
	local function add(sheet: Instance)
		if screens[sheet] or not sheet:IsA("BasePart") then
			return
		end
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Board"
		surface.Adornee = sheet
		surface.Face = Enum.NormalId.Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 44
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.ResetOnSpawn = false
		surface.MaxDistance = 260
		surface.Parent = gui
		screens[sheet] = UI.box(surface, 0, 0, sheet.Size.X * 44, sheet.Size.Y * 44, UI.paper)
		refresh()
	end
	app.hallChanged = refresh
	CollectionService:GetInstanceAddedSignal("HalfDrawBoard"):Connect(add)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawBoard")) do
		add(sheet)
	end
end

return Hall
