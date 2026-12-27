--!strict
-- Fills the two ranking boards in the Hall of Fame. Names, faces and counts only, never drawings.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UI = require(script.Parent.UI)
local Hall = {}

local medals = {
	{ back = Color3.fromHex("FFC83D"), row = Color3.fromHex("FFEBAE") },
	{ back = Color3.fromHex("CBD5E6"), row = Color3.fromHex("EEF2F8") },
	{ back = Color3.fromHex("E3A06B"), row = Color3.fromHex("FBE3CF") },
}
local notes = {
	week = "매주 월요일 0시에 새로 시작해요. 1등은 황금 붓을 멜 수 있어요.",
	all = "이 자리에 오르면 황금 거장 의상을 입을 수 있어요.",
}

local function draw(root: Frame, id: string, rows: { any }, sample: boolean)
	root:ClearAllChildren()
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	local foot = 54
	local tall = math.floor((h - foot - 14) / 10)
	if #rows == 0 then
		UI.mark(root, "trophy", w / 2 - 70, h * 0.2, 140, UI.gold)
		UI.text(root, "아직 비어 있어요", 20, h * 0.5, w - 40, 60, 50)
		UI.text(
			root,
			"그림을 완성하고 추천을 받으면 여기에 올라와요.",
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
	local note = if sample then "Studio 예시 순위예요. 실제 기록이 쌓이면 바뀌어요." else notes[id]
	UI.text(root, note, 16, h - foot, w - 32, foot - 6, 25, UI.muted)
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
