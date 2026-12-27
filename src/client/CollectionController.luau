--!strict
local UI = require(script.Parent.UI)
local Topics = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Topics)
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
	local base = if admin then 331 else 275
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
	if admin then
		UI.button(s, "관리자 모드", 6, 226, w - 35, 46, UI.gold, function()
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

return Collection
