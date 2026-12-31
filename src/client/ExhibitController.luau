--!strict
local T = require(script.Parent.Locale).text
-- Hangs drawings in the frames of the plaza. The Hall of Fame shows the same pictures to everybody. The round
-- gallery shows each player their own works, drawn on this device only, so nobody else can see them there.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Artist = require(Shared.BotArtist)
local Codec = require(Shared.ArtworkCodec)
local Config = require(Shared.Config)
local Layout = require(Shared.ExhibitLayout)
local Math = require(Shared.CanvasMath)
local TopicRules = require(Shared.TopicRules)
local Topics = require(script.Parent.Locale).topics
local Renderer = require(script.Parent.CanvasRenderer)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)
local Exhibit = {}

-- What hangs in one place. `pixels` is missing while the picture is on its way.
type Item = {
	kind: string, -- piece, bot, mine, hidden, empty
	id: string?,
	topic: number?,
	mode: number,
	pixels: buffer?,
	names: { string }?,
	likes: number?,
	liked: boolean?,
	mine: boolean?,
	failed: boolean?,
}
type Frame3 = { sheet: BasePart, set: string, index: number, root: Frame, shown: string }

local frames: { [Instance]: Frame3 } = {}
-- Pictures by work, kept while they can be needed again. The images made from them are let go of during rounds.
local hall: { [string]: buffer } = {}
local own: { [string]: buffer } = {}
local asked: { [string]: { times: number, at: number } } = {}
local bots: { [string]: { topic: number, pixels: buffer } } = {}
local medals = { Color3.fromHex("FFC83D"), Color3.fromHex("D5DCEA"), Color3.fromHex("E3A06B") }
local near, far = 72, 96
local ringOpen = false
local rng = Random.new()

local function feet(): Vector3?
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	return if body and body:IsA("BasePart") then body.Position else nil
end

local function byline(item: Item): string
	if item.kind == "bot" then
		return T("봇이 그렸어요")
	end
	local names = item.names or {}
	return if #names > 0 then table.concat(names, " · ") else T("익명 작가")
end

local function isWide(item: Item): boolean
	-- The first drawings were square for two people as well. They are the only small ones.
	return item.mode == 2 and not (item.pixels and buffer.len(item.pixels) == 16384)
end

local function paint(app: any, parent: GuiObject, item: Item): any
	local pixels = item.pixels :: buffer
	local old = buffer.len(pixels) == 16384
	local image = Renderer.new(
		parent,
		if old then 128 else 256,
		if old or item.mode == 2 then 128 else 256,
		app.settings.fallback
	)
	image.write(pixels)
	return image
end

-- Drawings by the bots fill places nobody has earned yet, and say so.
local function botItem(set: string, index: number): Item
	local key = set .. index
	local art = bots[key]
	if not art then
		local pick = rng:NextInteger(1, #Topics)
		while not TopicRules.fits(pick, 2) do
			pick = rng:NextInteger(1, #Topics)
		end
		local function random(): number
			return rng:NextNumber(0.4, 0.6)
		end
		art = {
			topic = pick,
			pixels = Math.compose(2, { Artist.tile(pick, 2, 1, random), Artist.tile(pick, 2, 2, random) }),
		}
		bots[key] = art
	end
	return { kind = "bot", topic = art.topic, mode = 2, pixels = art.pixels }
end

local function hallItem(app: any, set: string, index: number): Item?
	if not app.exhibit then
		return nil
	end
	local row = app.exhibit[set][index]
	if not row then
		return botItem(set, index)
	elseif row.hidden then
		return { kind = "hidden", mode = 2 }
	end
	return {
		kind = "piece",
		id = row.id,
		topic = row.topic,
		mode = row.mode,
		pixels = hall[row.id],
		names = row.names,
		likes = row.likes,
		liked = row.liked,
		mine = row.mine,
	}
end

-- The works on one board of the round gallery: one, or two above each other.
local function ownItems(app: any, index: number): { Item }
	local works = if app.profile then app.profile.works else {}
	local list = {}
	for row = 1, Layout.rows(#works) do
		local art = works[index + (row - 1) * Layout.ring.panels]
		if art then
			local try = asked[art.id]
			table.insert(list, {
				kind = if app.hidden[art.id] then "hidden" else "mine",
				id = art.id,
				topic = art.topicId,
				mode = art.mode,
				pixels = own[art.id],
				failed = not own[art.id] and try ~= nil and try.times >= 2 and os.clock() - try.at > 6,
			})
		end
	end
	return list
end

-- Story titles are whole sentences. They take two lines instead of shrinking until nobody can read them.
local function long(title: string): boolean
	return (utf8.len(title) or 0) > 14
end

local function heading(label: TextLabel, size: number)
	label.AutoLocalize = false
	if long(label.Text) then
		label.TextWrapped = true
		UI.fit(label, math.min(size, math.floor(label.Size.Y.Offset / 2.35)))
	end
end

-- One picture with its label, inside a rectangle of a sheet.
local function hang(app: any, sheet: Frame, y: number, w: number, h: number, item: Item, rank: number?)
	local title = if item.topic then Topics[item.topic] else ""
	local foot = math.floor(math.clamp(h * 0.18, 46, 84) * (if long(title) then 1.25 else 1))
	local room = h - foot
	local edge = math.floor(math.clamp(w * 0.022, 7, 14))
	if item.kind == "hidden" or not item.topic then
		UI.mark(sheet, "eye", w / 2 - 40, y + h * 0.3, 80, UI.faint)
		UI.text(sheet, T("숨긴 그림이에요"), 10, y + h * 0.3 + 88, w - 20, 40, 30, UI.muted)
		return
	end
	local pw, ph = Layout.fit(w - edge * 2, room - edge - 10, isWide(item))
	local mat = UI.box(sheet, (w - pw) / 2 - 3, y + edge + (room - edge - 10 - ph) / 2 - 3, pw + 6, ph + 6, UI.ink, 4)
	local canvas = UI.box(mat, 3, 3, pw, ph, UI.white)
	if item.pixels then
		paint(app, canvas, item)
	else
		local text = if item.failed then T("지금은 볼 수 없어요") else T("그림을 거는 중…")
		UI.text(canvas, text, 8, ph / 2 - 24, pw - 16, 48, 30, UI.muted)
	end
	local top = y + room
	local size = math.floor(math.min(foot * 0.78, 66))
	local left = edge + 2
	if rank then
		local badge = UI.box(sheet, left, top + (foot - size) / 2, size, size, medals[rank] or UI.warm, size / 2)
		UI.outline(badge, 3)
		UI.text(badge, tostring(rank), 0, 0, size, size, math.floor(size * 0.6))
		left += size + 10
	end
	local right = w - edge
	if item.likes then
		local wide = math.floor(size * 1.9)
		local pill = UI.box(sheet, right - wide, top + (foot - size) / 2, wide, size, UI.ink, size / 2)
		UI.mark(pill, "thumb", size * 0.28, size * 0.27, size * 0.46, UI.gold)
		UI.text(pill, tostring(item.likes), size * 0.84, 0, size * 0.92, size, math.floor(size * 0.54), UI.white)
		right -= wide + 8
	end
	if item.kind == "mine" then
		heading(UI.text(sheet, title, left, top, right - left, foot - 4, math.floor(foot * 0.5)), 40)
	else
		heading(
			UI.text(
				sheet,
				title,
				left,
				top + foot * 0.02,
				right - left,
				foot * 0.56,
				math.floor(foot * 0.46),
				nil,
				true
			),
			40
		)
		UI.text(
			sheet,
			byline(item),
			left,
			top + foot * 0.55,
			right - left,
			foot * 0.34,
			math.floor(foot * 0.28),
			UI.muted,
			true
		)
	end
end

local function invite(sheet: Frame, w: number, h: number, first: boolean)
	UI.mark(
		sheet,
		if first then "brush" else "star",
		w / 2 - (if first then 55 else 30),
		h * 0.27,
		if first then 110 else 60,
		if first then UI.coral else UI.faint
	)
	if first then
		UI.text(sheet, T("첫 작품을 기다려요"), 14, h * 0.52, w - 28, 52, 40)
		local hint = UI.text(
			sheet,
			T("완성 화면에서 저장하면 여기에 걸려요"),
			24,
			h * 0.63,
			w - 48,
			76,
			27,
			UI.muted
		)
		hint.TextWrapped = true
		UI.fit(hint, 27)
	else
		UI.text(sheet, T("다음 작품 자리"), 14, h * 0.46, w - 28, 40, 26, UI.muted)
	end
end

-- Everything that changes the look of a frame, in one string.
local function describe(items: { Item }): string
	local parts = {}
	for _, item in ipairs(items) do
		table.insert(
			parts,
			table.concat({
				item.kind,
				item.id or "",
				tostring(item.topic),
				tostring(item.likes),
				tostring(item.pixels ~= nil),
				tostring(item.failed),
				table.concat(item.names or {}, ","),
			}, "/")
		)
	end
	return table.concat(parts, "|")
end

-- Brings one frame up to date. Returns whether it had to draw.
local function update(app: any, frame: Frame3, awake: boolean): boolean
	local items: { Item } = {}
	local blank = ""
	if not awake or (frame.set == "mine" and not ringOpen) then
		blank = "asleep"
	elseif frame.set == "mine" then
		items = ownItems(app, frame.index)
		blank = if not app.profile then "asleep" elseif #app.profile.works == 0 then "invite" else "next"
	else
		local item = hallItem(app, frame.set, frame.index)
		if item then
			items[1] = item
		end
		blank = "asleep"
	end
	local key = (if #items > 0 then describe(items) else blank) .. tostring(app.settings.fallback)
	if key == frame.shown then
		return false
	end
	frame.shown = key
	local root = frame.root
	root:ClearAllChildren()
	local w, h = root.Size.X.Offset, root.Size.Y.Offset
	if #items == 0 then
		if blank ~= "asleep" then
			invite(root, w, h, blank == "invite" and frame.index == 1)
		end
		return true
	end
	local rows = if frame.set == "mine" then Layout.rows(#app.profile.works) else 1
	for i, item in ipairs(items) do
		local rank = if item.kind == "piece" then frame.index else nil
		hang(app, root, (i - 1) * h / rows, w, h / rows, item, rank)
		if i > 1 then
			UI.box(root, 0, (i - 1) * h / rows - 2, w, 4, UI.faint)
		end
	end
	if #items < rows then
		UI.mark(root, "star", w / 2 - 26, h * 0.75 - 26, 52, UI.faint)
	end
	return true
end

-- Asks for own works one at a time, within the server's allowance and behind anything the works page wants.
local function fetch(app: any)
	if not ringOpen or app.state.state ~= "Lobby" or app.page ~= "lobby" or not app.profile then
		return
	end
	local now = os.clock()
	if now - (app.lastArtwork or -1) < 0.7 then
		return
	end
	for _, art in ipairs(app.profile.works) do
		local try = asked[art.id]
		if not own[art.id] and not app.hidden[art.id] and (not try or (try.times < 2 and now - try.at > 8)) then
			asked[art.id] = { times = if try then try.times + 1 else 1, at = now }
			app.lastArtwork = now
			app.send("OpenArtwork", art.id, true)
			return
		end
	end
end

-- A picture that the server opened, for this gallery or for the works page.
function Exhibit.artwork(app: any, art: any)
	if not art.review and app.profile then
		own[art.id] = art.pixels
		-- Forget pictures of works that were deleted.
		local kept: { [string]: boolean } = {}
		for _, item in ipairs(app.profile.works) do
			kept[item.id] = true
		end
		for id in pairs(own) do
			if not kept[id] then
				own[id] = nil
			end
		end
	end
end

function Exhibit.picture(app: any, id: string, encoded: string)
	hall[id] = Codec.decode(encoded)
	if app.page == "piece" and app.pieceId == id then
		app.render()
	end
end

function Exhibit.receive(app: any, packet: any)
	app.exhibit = packet
	-- The server sends a picture again when it comes back, so nothing off the walls is kept.
	local kept: { [string]: boolean } = {}
	for _, set in ipairs({ packet.best, packet.week }) do
		for _, row in ipairs(set) do
			if row.id then
				kept[row.id] = true
			end
		end
	end
	for id in pairs(hall) do
		if not kept[id] then
			hall[id] = nil
		end
	end
	if app.page == "piece" then
		app.render()
	end
end

-- Enlarged view ---------------------------------------------------------------------------------------

-- Everything in the hall in walking order, so a thumb can go through it without walking.
local function sequence(app: any): { { set: string, index: number } }
	local list = {}
	for _, part in ipairs({ { "best", Config.Exhibit.Best }, { "week", Config.Exhibit.Week } } :: { { any } }) do
		for i = 1, part[2] do
			local item = hallItem(app, part[1], i)
			if item and item.kind ~= "hidden" then
				table.insert(list, { set = part[1], index = i })
			end
		end
	end
	return list
end

local function vote(app: any, item: Item)
	if item.liked then
		app.toast(T("이미 추천한 그림이에요."))
		return
	end
	-- The server confirms and sends the new count to everybody.
	for _, set in ipairs({ "best", "week" }) do
		for _, row in ipairs(app.exhibit[set]) do
			if row.id == item.id then
				row.liked = true
			end
		end
	end
	item.liked = true
	Sound.play("pop")
	app.send("Exhibit", "like", item.id)
end

function Exhibit.mount(app: any): any
	local list = sequence(app)
	local w, h = app.w, app.h
	UI.backdrop(app, UI.ink, true).BackgroundTransparency = 0.08
	local root = UI.box(app.root, 0, 0, w, h, nil)
	if #list == 0 then
		UI.text(root, T("그림을 준비하고 있어요"), 20, h / 2 - 25, w - 40, 50, 24, UI.white)
		UI.button(root, "", w - 56, 12, 44, 44, UI.white, app.close, "close")
		return nil
	end
	local place = 1
	for i, spot in ipairs(list) do
		if app.piece and spot.set == app.piece.set and spot.index == app.piece.index then
			place = i
		end
	end
	local spot = list[place]
	local item = hallItem(app, spot.set, spot.index) :: Item
	app.pieceId = item.id
	local r = Layout.viewer(w, h, isWide(item))
	local a = r.art
	local tint = if item.kind == "piece" then medals[spot.index] or UI.mint else UI.lilac
	local body = UI.box(root, a.x - 8, a.y - 8, a.w + 16, a.h + 16, tint, 9)
	local canvas = UI.box(body, 8, 8, a.w, a.h, UI.white)
	if item.pixels then
		paint(app, canvas, item)
	else
		UI.text(canvas, T("그림을 불러오는 중…"), 8, a.h / 2 - 20, a.w - 16, 40, 20, UI.muted)
	end
	local c = r.info
	local card = UI.card(root, c.x, c.y, c.w, c.h, UI.paper, 18)
	UI.button(
		if r.flat then card else root,
		"",
		if r.flat then c.w - 50 else w - 56,
		6,
		44,
		44,
		UI.white,
		app.close,
		"close"
	)
	local label = if item.kind == "bot"
		then T("봇 그림")
		else (if spot.set == "best" then T("역대 ") else T("이번 주 ")) .. spot.index .. (if require(
				script.Parent.Locale
			).code == "ko"
			then "위"
			else "")
	local tag = UI.box(card, 12, 12, 104, 30, tint, 15)
	UI.outline(tag, 2)
	UI.text(tag, label, 6, 0, 92, 30, 16)
	local span = c.w - 24
	local base = c.h - 104
	local title = Topics[item.topic :: number]
	local tall = if long(title) then math.clamp(base - 75, 34, 62) else 34
	-- Three lines on a narrow card, two on a wide one.
	heading(UI.text(card, title, 12, 51, span, tall, 26, nil, true), if span < 230 and tall > 56 then 17 else 26)
	local under = 50 + tall
	local credit = UI.text(card, byline(item), 12, under, span, math.clamp(base - under - 4, 20, 44), 15, UI.ink2, true)
	credit.TextYAlignment = Enum.TextYAlignment.Top
	credit.TextWrapped = true
	UI.fit(credit, 15)
	if item.kind == "bot" then
		local note = UI.text(
			card,
			T("추천을 많이 받은 그림이 이 자리에 걸려요."),
			12,
			base,
			span,
			46,
			15,
			UI.muted,
			true
		)
		note.TextWrapped = true
		UI.fit(note, 15)
	elseif item.mine then
		local pill = UI.box(card, 12, base, span, 44, UI.gold, 14)
		UI.mark(pill, "thumb", 14, 12, 20)
		UI.text(
			pill,
			T("내 그림이 받은 추천 ") .. (item.likes or 0) .. T("개"),
			42,
			0,
			span - 50,
			44,
			17,
			nil,
			true
		)
	else
		local wide = span - 74
		UI.button(
			card,
			(if item.liked then T("추천 완료 ") else T("추천 ")) .. (item.likes or 0),
			12,
			base,
			wide,
			46,
			if item.liked then UI.mint else UI.gold,
			function()
				vote(app, item)
				app.render()
			end,
			"thumb"
		)
		UI.button(card, T("신고"), 12 + wide + 8, base, 66, 46, UI.white, function()
			app.confirm(T("이 그림을 내리고 다시 심사를 요청할까요?"), function()
				app.send("Exhibit", "report", item.id)
				app.close()
			end)
		end)
	end
	local function turn(by: number)
		local to = list[(place - 1 + by) % #list + 1]
		app.piece = to
		app.render()
	end
	local half = (span - 8) / 2
	UI.button(card, T("이전"), 12, c.h - 52, half, 44, UI.white, function()
		turn(-1)
	end)
	UI.button(card, T("다음"), 20 + half, c.h - 52, half, 44, UI.white, function()
		turn(1)
	end)
	return nil
end

-- In the plaza ----------------------------------------------------------------------------------------

local function enlarge(app: any, frame: Frame3)
	if app.state.state ~= "Lobby" or app.page ~= "lobby" then
		return
	end
	if frame.set == "mine" then
		local item = ownItems(app, frame.index)[1]
		if item then
			Sound.play("click")
			app.workId = item.id
			app.open("works")
		end
		return
	end
	local item = hallItem(app, frame.set, frame.index)
	if item and item.kind ~= "hidden" then
		Sound.play("click")
		app.piece = { set = frame.set, index = frame.index }
		app.open("piece")
	end
end

-- The frame a player stands in front of, on the same floor.
local function closest(spot: Vector3, private: boolean, reach: number): Frame3?
	local best, least = nil, reach
	for _, frame in pairs(frames) do
		if (frame.set == "mine") == private then
			local at = frame.sheet.Position
			local apart = Vector3.new(at.X - spot.X, 0, at.Z - spot.Z).Magnitude
			if apart < least and at.Y - spot.Y > -4 and at.Y - spot.Y < 10 then
				best, least = frame, apart
			end
		end
	end
	return best
end

-- A strip along the bottom about the nearest picture. It takes the place of the start buttons while it shows.
function Exhibit.strip(app: any, r: any): () -> boolean
	local holder = UI.box(app.root, 0, 0, app.w, app.h, nil)
	holder.Name = "ExhibitStrip"
	holder.Visible = false
	local seen = ""
	local function build(frame: Frame3?, item: Item?, inRing: boolean)
		holder:ClearAllChildren()
		local card = UI.card(holder, r.x, r.y, r.w, r.h, UI.paper, 16)
		local right = r.w - 4
		if frame and item then
			right -= 92
			UI.button(card, T("크게 보기"), right, 4, 92, 44, UI.white, function()
				enlarge(app, frame)
			end)
			right -= 5
			if item.kind == "piece" and not item.mine then
				right -= 72
				UI.button(
					card,
					if item.liked then T("완료") else T("추천"),
					right,
					4,
					72,
					44,
					if item.liked then UI.mint else UI.gold,
					function()
						vote(app, item)
					end,
					"thumb"
				)
				right -= 5
			end
		end
		local badge = UI.box(card, 7, 7, 38, 38, if inRing then UI.lilac else UI.gold, 12)
		UI.mark(badge, if inRing then "works" else "trophy", 9, 9, 20)
		local count = if app.profile then #app.profile.works else 0
		local title, tip
		if inRing then
			title = if item and item.topic
				then Topics[item.topic]
				elseif count > 0 then T("내 작품 전시장")
				else T("아직 작품이 없어요")
			tip = if count > 0
				then T("내 작품 ") .. count .. T("점 · 나만 보여요")
				else T("완성한 그림을 저장하면 여기에 걸려요")
		elseif item then
			title = Topics[item.topic :: number]
			tip = byline(item)
		end
		local two = long(title or "")
		heading(
			UI.text(card, title or "", 53, if two then 3 else 5, right - 57, if two then 31 else 23, 16, nil, true),
			16
		)
		UI.text(card, tip or "", 53, if two then 34 else 28, right - 57, if two then 14 else 18, 13, UI.ink2, true)
	end
	return function(): boolean
		local spot = feet()
		if not spot then
			holder.Visible = false
			return false
		end
		local inRing = Layout.ringDistance(spot.X, spot.Z) < Layout.ring.radius
		local frame: Frame3? = nil
		local item: Item? = nil
		if inRing then
			frame = closest(spot, true, 60)
			item = if frame then ownItems(app, frame.index)[1] else nil
		elseif Layout.inHall(spot.X, spot.Y, spot.Z) then
			frame = closest(spot, false, 17)
			item = if frame then hallItem(app, frame.set, frame.index) else nil
			if item and item.kind == "hidden" then
				item = nil
			end
		end
		local show = inRing or item ~= nil
		holder.Visible = show
		if not show then
			seen = ""
			return false
		end
		local key = tostring(inRing)
			.. (if frame then frame.set .. frame.index else "")
			.. (if item then describe({ item }) .. tostring(item.liked) else "none")
			.. (if app.profile then #app.profile.works else 0)
		if key ~= seen then
			seen = key
			build(frame, item, inRing)
		end
		return true
	end
end

function Exhibit.start(app: any, parent: Instance)
	local function add(sheet: Instance)
		local set, index = sheet:GetAttribute("Set"), sheet:GetAttribute("Index")
		if frames[sheet] or not sheet:IsA("BasePart") or type(set) ~= "string" or type(index) ~= "number" then
			return
		end
		local density = if sheet.Size.X > 10 then 40 else 50
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Exhibit"
		surface.Adornee = sheet
		surface.Face = Enum.NormalId.Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = density
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.ResetOnSpawn = false
		surface.Active = false
		surface.MaxDistance = if set == "mine" then 130 else 220
		surface.Parent = parent
		local root = UI.box(surface, 0, 0, sheet.Size.X * density, sheet.Size.Y * density, UI.paper)
		local frame: Frame3 = { sheet = sheet, set = set, index = index, root = root, shown = "" }
		frames[sheet] = frame
		task.spawn(function()
			local click = sheet:WaitForChild("ClickDetector", 10)
			if click and click:IsA("ClickDetector") then
				click.MouseClick:Connect(function()
					enlarge(app, frame)
				end)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("HalfDrawExhibit"):Connect(add)
	for _, sheet in ipairs(CollectionService:GetTagged("HalfDrawExhibit")) do
		add(sheet)
	end
	task.spawn(function()
		while true do
			local spot = feet()
			if spot then
				local apart = Layout.ringDistance(spot.X, spot.Z)
				-- Two distances, so walking along the edge does not load and drop the pictures again and again.
				ringOpen = apart < (if ringOpen then far else near)
			end
			-- During a round the drawing canvas gets all the picture memory.
			local phase = app.state.state
			local awake = phase == "Lobby" or phase == "Queued"
			fetch(app)
			for _, frame in pairs(frames) do
				-- One picture per step keeps the walk smooth on a phone.
				if update(app, frame, awake) and awake then
					break
				end
			end
			task.wait(0.12)
		end
	end)
end

return Exhibit
