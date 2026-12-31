--!strict
local T = require(script.Parent.Locale).text
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local TextChatService = game:GetService("TextChatService")
local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("HalfDraw")
local Catalog = require(script.Parent.LocalCatalog)
local Config = require(Shared:WaitForChild("Config"))
local events = ReplicatedStorage:WaitForChild("HalfDrawEvents")
local UI = require(script.Parent.UI)
local Lobby = require(script.Parent.LobbyController)
local Quiz = require(script.Parent.QuizController)
local Session = require(script.Parent.DrawingSession)
local Drawing = require(script.Parent.DrawingController)
local Result = require(script.Parent.ResultController)
local Shop = require(script.Parent.ShopController)
local Coins = require(script.Parent.CoinController)
local Collection = require(script.Parent.CollectionController)
local Admin = require(script.Parent.AdminController)
local Lock = require(script.Parent.InputLock)
local Sound = require(script.Parent.Sound)
local Scenery = require(script.Parent.SceneryController)
local Gallery = require(script.Parent.GalleryController)
local Hall = require(script.Parent.HallController)
local Costume = require(script.Parent.CostumeController)
local Plate = require(script.Parent.PlateController)
local Trail = require(script.Parent.TrailController)
local Peek = require(script.Parent.PeekController)
local Guide = require(script.Parent.GuideController)
local QuizBoard = require(script.Parent.QuizBoardController)
local Exhibit = require(script.Parent.ExhibitController)
local Arrival = require(script.Parent.ArrivalController)

for _, name in ipairs({
	"ChatWindowConfiguration",
	"ChatInputBarConfiguration",
	"BubbleChatConfiguration",
	"ChannelTabsConfiguration",
}) do
	local config = TextChatService:FindFirstChildOfClass(name)
	if config then
		(config :: any).Enabled = false
	end
end

-- The chat window and player list cover the HUD. Players stay reachable from the Roblox menu.
for _, kind in ipairs({ Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack }) do
	StarterGui:SetCoreGuiEnabled(kind, false)
end

local gui = Instance.new("ScreenGui")
gui.Name = "HalfDraw"
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- Page backgrounds should reach the screen edge behind a notch.
gui.ClipToDeviceSafeArea = false
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = player:WaitForChild("PlayerGui")
local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.Name = "SafeArea"
root.Parent = gui
local banner = UI.box(gui, 0, 0, 300, 45, UI.ink, 13)
banner.ZIndex = 100
banner.Visible = false
local message = UI.text(banner, "", 9, 2, 282, 41, 16, UI.white)
local noticeNumber = 0
local app: any = {
	root = root,
	state = { state = "Lobby" },
	page = "lobby",
	two = 0,
	four = 0,
	settings = { reduce = GuiService.ReducedMotionEnabled, fallback = false, sound = true, music = true },
	category = "outfit",
	adminTab = 4,
	adminKind = "outfit",
	borrowed = {}, -- what an admin is trying on, by kind
	hidden = {},
	saved = {},
	played = {},
	totals = {},
	reacted = {},
	votes = {},
	tried = {},
	zoomByMode = {},
}
local view: any = nil

local function event(name: string): RemoteEvent
	return events:WaitForChild(name) :: RemoteEvent
end

function app.send(name: string, ...: any)
	event(name):FireServer(...)
end

function app.toast(text: string)
	text = require(script.Parent.Locale).message(text)
	noticeNumber += 1
	local id = noticeNumber
	local width = math.min(480, root.AbsoluteSize.X - 16)
	local y = if app.state.state == "Drawing" then 2 else 55
	UI.place(banner, (root.AbsoluteSize.X - width) / 2, y, width, 45)
	if not app.settings.reduce then
		local home = banner.Position
		banner.Position = home - UDim2.fromOffset(0, 18)
		TweenService:Create(banner, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = home,
		}):Play()
	end
	UI.place(message, 9, 2, width - 18, 41)
	message.Text = text
	banner.Visible = true
	task.delay(2.6, function()
		if id == noticeNumber then
			banner.Visible = false
		end
	end)
end

function app.confirm(title: string, action: () -> ())
	local cover = UI.backdrop(app, UI.ink, true)
	cover.BackgroundTransparency = 0.35
	cover.ZIndex = 40
	cover.Name = "Confirmation"
	local w = math.min(400, app.w - 30)
	-- Consent has to be readable, so a long question gets a taller card instead of tiny letters.
	local extra = if (utf8.len(title) or 0) > 48 then 32 else 0
	-- The cover bleeds past the safe area, so centre on the cover itself.
	local x, y = (cover.Size.X.Offset - w) / 2, (cover.Size.Y.Offset - 158 - extra) / 2
	local panel = UI.card(cover, x, y, w, 158 + extra, UI.paper, 22)
	local prompt = UI.text(panel, title, 14, 14, w - 28, 62 + extra, 21)
	prompt.TextWrapped = true
	UI.fit(prompt, if extra > 0 then 16 else 18)
	UI.button(panel, T("취소"), 16, 90 + extra, w / 2 - 22, 50, UI.white, function()
		cover:Destroy()
	end)
	UI.button(panel, T("확인"), w / 2 + 6, 90 + extra, w / 2 - 22, 50, UI.mint, function()
		cover:Destroy()
		action()
	end)
end

function app.tint(kind: string, fallback: Color3): Color3
	local id = app.borrowed[kind] or (app.profile and app.profile.shop.equipped[kind])
	local item = id and Catalog.byId[id]
	return if item then Color3.fromHex(item.tint) else fallback
end

function app.render()
	local v = root.AbsoluteSize
	if v.X < 1 or v.Y < 1 then
		return
	end
	if view and view.cleanup then
		view.cleanup()
	end
	view = nil
	root:ClearAllChildren()
	app.w = math.floor(v.X)
	app.h = math.floor(v.Y)
	-- The stretch of the Roblox top bar that holds no system buttons, in page coordinates.
	local inset, left = GuiService.TopbarInset, root.AbsolutePosition.X
	app.free = if inset.Height > 0
		then { left = inset.Min.X - left, right = math.min(inset.Max.X - left, app.w), height = inset.Height }
		else nil
	local phase = app.state.state
	Sound.enabled = app.settings.sound
	local relaxed = phase == "Lobby" or phase == "Queued"
	Sound.music(if not app.settings.music then nil elseif relaxed then "plaza" else "drawing")
	if app.page == "lobby" and not app.report then
		app.modal = nil
	end
	Lock.set((phase ~= "Lobby" and phase ~= "Queued") or app.page ~= "lobby")
	if phase == "Drawing" then
		view = Drawing.mount(app)
	elseif phase == "Preparing" or phase == "Finalizing" then
		view = Lobby.intermission(app)
	elseif phase == "Reveal" or app.page == "art" then
		view = Result.mount(app)
	elseif app.page == "quiz" or app.page == "quizReview" then
		view = Quiz.mount(app)
	elseif app.page == "piece" then
		view = Exhibit.mount(app)
	elseif app.page == "hall" then
		view = Hall.mount(app)
	elseif app.page == "shop" then
		view = Shop.mount(app)
	elseif app.page == "coins" then
		Coins.mount(app)
	elseif app.page == "peek" then
		view = Peek.mount(app)
	elseif app.page == "works" then
		view = Collection.works(app)
	elseif app.page == "settings" then
		Collection.settings(app)
	elseif app.page == "flags" then
		Collection.flags(app)
	elseif app.page == "admin" then
		view = Admin.mount(app)
	else
		view = Lobby.mount(app)
	end
end

-- `about` is a catalogue id for the shop and a player for the peek card.
function app.open(page: string, about: any)
	if app.state.state ~= "Lobby" or not app.profile then
		return
	end
	if app.page == "quiz" or app.page == "quizReview" then
		Quiz.leave(app)
	end
	if page == "quizReview" and not app.profile.admin then
		return
	end
	if page == "quiz" or page == "quizReview" then
		Quiz.enter(app, page == "quizReview")
	elseif page == "shop" then
		local item = type(about) == "string" and Catalog.byId[about]
		if item then
			app.category, app.pick = item.kind, item.id
		end
		app.send("Shop", "open")
	elseif page == "peek" then
		app.peeked = about
	elseif page == "admin" then
		if not app.profile.admin then
			return
		end
		if app.adminTab == 3 then
			app.send("Admin", "inbox", "", false)
		else
			app.send("Admin", "open")
		end
	end
	if page ~= "art" and page ~= "works" then
		app.workId = nil
	end
	app.page = page
	app.drawer = nil
	app.report = nil
	app.render()
end

-- Showcase figures: wear the item at once, or open the shop when that is not possible.
function app.try(id: string)
	local again = app.tried[id] and os.clock() - app.tried[id] < Config.TryAgain
	local own = false
	for _, row in ipairs(if app.profile then app.profile.shop.items else {}) do
		own = own or (row.id == id and row.own)
	end
	if own or again then
		app.open("shop", id)
	else
		app.send("TryOn", id)
	end
end

function app.close()
	app.open("lobby")
end

event("QuizState").OnClientEvent:Connect(function(packet)
	Quiz.receive(app, packet)
end)

event("QuizBoard").OnClientEvent:Connect(function(packet)
	QuizBoard.receive(app, packet)
end)

event("ExhibitState").OnClientEvent:Connect(function(packet)
	Exhibit.receive(app, packet)
end)

event("ExhibitArt").OnClientEvent:Connect(function(id, encoded)
	Exhibit.picture(app, id, encoded)
end)

event("Profile").OnClientEvent:Connect(function(packet)
	app.profile = packet
	if
		app.state.state == "Lobby"
		and (
			(app.page == "art" and app.art and not app.art.review and not app.report)
			or (app.page ~= "art" and app.page ~= "admin" and app.page ~= "quiz" and app.page ~= "quizReview")
		)
	then
		app.render()
	end
end)
event("Queues").OnClientEvent:Connect(function(two, four)
	app.two = two
	app.four = four
end)
event("Menu").OnClientEvent:Connect(function(page, item)
	if page == "try" then
		app.try(item)
	else
		app.open(page, item)
	end
end)
event("Notice").OnClientEvent:Connect(function(text, code)
	app.toast(text)
	if code == "saved" and app.state.state == "Reveal" then
		app.saved[app.state.id] = true
		app.render()
	elseif code == "quizConsent" and app.state.state == "Reveal" and not app.report then
		app.render()
	elseif code == "deleted" and app.page == "art" then
		app.open("works")
	elseif code == "reviewed" and app.page == "art" then
		app.open("admin")
	end
end)
event("MatchState").OnClientEvent:Connect(function(packet)
	if app.page == "quiz" or app.page == "quizReview" then
		Quiz.leave(app)
	end
	local wasMissing = app.state.missing
	app.state = packet
	app.page = "lobby"
	app.art = nil
	app.workId = nil
	app.report = nil
	if packet.state == "Drawing" then
		if packet.missing and not wasMissing then
			app.toast(T("빈 자리가 생겼어요. 결과 보기 또는 나가기를 선택하세요."))
		end
		if app.doc and app.doc.id == packet.id then
			app.doc.update(packet)
			return
		end
		app.doc = Session.new(packet, app.send, app.toast)
		app.doc.zoom = app.zoomByMode[packet.mode] == true
	elseif packet.state == "Lobby" and app.switchTo then
		local mode = app.switchTo
		app.switchTo = nil
		app.send("QueueJoin", mode)
	elseif packet.state == "Preparing" then
		app.switchTo = nil
		app.saved = {}
		app.played = {}
	end
	app.render()
	if packet.state ~= "Drawing" then
		app.doc = nil
	end
end)
event("StrokeAck").OnClientEvent:Connect(function(id, seq, reason)
	if app.doc and app.doc.id == id then
		app.doc.ack(seq, reason)
	end
end)
event("RevealResult").OnClientEvent:Connect(function(packet)
	if app.state.id ~= packet.id or (app.state.state ~= "Finalizing" and app.state.state ~= "Drawing") then
		return
	end
	app.state = packet
	app.page = "lobby"
	app.reacted = {}
	app.totals = {}
	app.votes = {}
	app.voted = nil
	app.render()
	app.doc = nil
end)
event("Reactions").OnClientEvent:Connect(function(id, totals, reacted)
	if app.state.id == id then
		app.totals = totals
		app.reacted = reacted
	end
end)
event("Votes").OnClientEvent:Connect(function(id, totals, slot)
	if app.state.id == id then
		app.votes = totals
		if slot and not app.voted then
			app.toast(T("추천 완료! 라운드가 끝나면 전당에 반영돼요."))
		end
		app.voted = slot
	end
end)
event("Hall").OnClientEvent:Connect(function(packet)
	app.hall = packet
	if app.page == "hall" then
		app.render()
	end
	if app.hallChanged then
		app.hallChanged()
	end
end)
event("Trial").OnClientEvent:Connect(function(id, ends)
	app.trial = { id = id, ends = ends, till = os.clock() + 10 }
	app.tried[id] = os.clock()
	if app.state.state ~= "Lobby" then
		return
	end
	if ends > 0 then
		-- Leave the shop and look at the new clothes among everyone else.
		app.open("lobby")
		local item = Catalog.byId[id]
		Lock.show(item ~= nil and item.kind ~= "gear" and item.kind ~= "trail")
		Sound.play("pop")
	elseif app.page == "lobby" then
		app.render()
	end
end)
event("Artwork").OnClientEvent:Connect(function(art)
	Exhibit.artwork(app, art)
	if app.state.state ~= "Lobby" then
		return
	end
	if app.page == "works" and not art.review and view and view.preview then
		view.preview(art)
	elseif app.page == "admin" and art.review then
		app.art = art
		app.open("art")
	end
end)
event("AdminState").OnClientEvent:Connect(function(kind, value, ids)
	if not app.profile or not app.profile.admin then
		return
	end
	if kind == "catalog" then
		app.catalog = value
		app.passIds = ids
	elseif kind == "inbox" then
		app.inbox = value
	elseif kind == "wear" then
		app.borrowed = value
		if app.trial and app.trial.ends == 0 then
			app.trial = nil
		end
		if app.page == "admin" and view and view.worn then
			view.worn()
		elseif app.state.state == "Lobby" and (app.page == "admin" or app.page == "lobby") then
			app.render()
		end
		return
	end
	if app.page == "admin" then
		app.render()
	end
end)

local resize = false
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	resize = true
end)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
	resize = true
end)
RunService.RenderStepped:Connect(function()
	if resize then
		resize = false
		app.render()
	elseif view and view.tick then
		view.tick()
	end
end)
gui.Destroying:Connect(function()
	Lock.set(false)
	if view and view.cleanup then
		view.cleanup()
	end
end)
app.render()
Scenery.start(app)
Gallery.start(app, player:WaitForChild("PlayerGui"))
Hall.start(app, player:WaitForChild("PlayerGui"))
Costume.start(app)
Plate.start(app, player:WaitForChild("PlayerGui"))
Trail.start(app)
Peek.start(app)
Guide.start(app, player:WaitForChild("PlayerGui"))
QuizBoard.start(app, player:WaitForChild("PlayerGui"))
Exhibit.start(app, player:WaitForChild("PlayerGui"))
task.spawn(Arrival.start, app)
task.spawn(function()
	repeat
		app.send("Hello", require(script.Parent.Locale).code)
		task.wait(5)
	until app.profile ~= nil
end)
