--!strict
local T = require(script.Parent.Locale).text
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Challenge = require(Shared.Challenge)
local Layout = require(Shared.DrawingLayout)
local TopicRules = require(Shared.TopicRules)
local Topics = require(script.Parent.Locale).topics
local UI = require(script.Parent.UI)
local P = require(script.Parent.PaintUI)
local Tools = require(script.Parent.PaintTools)
local Panel = require(script.Parent.PaintPanel)
local Paper = require(script.Parent.DrawingPaper)
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local Drawing = {}

function Drawing.mount(app: any): any
	local doc, packet = app.doc, app.state
	local layout = Layout.compute(app.w, app.h, packet.mode, app.free, doc.zoom)
	UI.backdrop(app, app.tint("paper", Color3.fromHex("FFE2C4")))
	local root = UI.box(app.root, 0, 0, app.w, app.h, nil)
	root.Name = "Studio"
	P.card(root, layout.dock, "Toolbox")
	if layout.header then
		P.card(root, layout.header, "Header")
	end
	P.tile(root, "Leave", layout.home, "home", nil, UI.ink, function()
		doc.finish()
		app.confirm(T("로비로 돌아갈까요? 내 그림은 사라져요."), function()
			app.send("ExitMatch", packet.id, false)
		end)
	end)
	local topic = layout.topic
	local goal = Challenge.goals[packet.challenge]
	local hint = P.hit(root, "Mission", topic.x, topic.y, topic.w, topic.h, function()
		app.toast(
			Topics[packet.topicId]
				.. " · "
				.. T(goal.hint)
				.. " · "
				.. Challenge.progress(packet.challenge, doc.board.pixels, packet.region, packet.mode)
				.. "/"
				.. goal.target
		)
	end)
	local story = TopicRules.isStory(packet.topicId)
	local sub = if layout.compact or story then 0 else math.floor(topic.h * 0.4)
	local title =
		UI.text(hint, Topics[packet.topicId], 1, 0, topic.w - 2, topic.h - sub, math.clamp(topic.h * 0.5, 14, 26))
	title.Name = "Topic"
	title.AutoLocalize = false
	UI.wrap(title, 26)
	local counter = UI.text(hint, "", 1, topic.h - sub, topic.w - 2, sub, math.min(15, sub - 1), P.blue)
	counter.Visible = not layout.compact and not story
	local track = UI.box(root, topic.x + 4, topic.y + topic.h + 1, topic.w - 8, 4, P.pale, 3)
	local bar = UI.box(track, 0, 0, topic.w - 8, 4, UI.mint, 3)
	local r = layout.clock
	local timer = UI.box(root, r.x, r.y, r.w, r.h - 4, UI.ink, 12)
	timer.AnchorPoint = Vector2.new(0.5, 0.5)
	timer.Position += UDim2.fromOffset(r.w / 2, r.h / 2)
	local clock = UI.text(timer, "", 2, 0, r.w - 4, r.h - 4, 22, UI.white)
	local doneRect = layout.done
	local done =
		UI.button(root, "", doneRect.x + 2, doneRect.y + 2, doneRect.w - 4, doneRect.h - 4, UI.mint, doc.complete)
	done.Name = "Submit"
	local doneText = UI.text(done, "", 3, 0, doneRect.w - 10, doneRect.h - 8, 19)

	local bind, release = P.dragger()
	local paint, disconnect = Paper.mount(root, app, layout, bind)
	local tools, unbind = Tools.mount(root, app, layout)
	local panel = Panel.mount(root, app, layout, bind)
	local total = TopicRules.seconds(packet.topicId)
	local lastSecond = -1
	local progressAt = 0
	local changed = true
	local function tick()
		local now = os.clock()
		local left = packet.deadline - workspace:GetServerTimeNow()
		local seconds = math.max(0, math.ceil(left))
		local share = math.clamp(left / total, 0, 1)
		bar.Size = UDim2.fromScale(share, 1)
		if seconds ~= lastSecond then
			lastSecond = seconds
			clock.Text = tostring(seconds) .. T("초")
			timer.BackgroundColor3 = if seconds <= 10 then UI.red else UI.ink
			bar.BackgroundColor3 = if seconds <= 10 then UI.coral elseif share < 0.5 then UI.gold else UI.mint
			if seconds <= 10 and seconds > 0 then
				Sound.play("hurry", if seconds <= 3 then 1.35 else 1)
				if not app.settings.reduce then
					Effects.pop(timer, 1.1)
				end
			end
		end
		doc.step(now, left)
		changed = paint() or changed
		if changed and now >= progressAt then
			changed = false
			progressAt = now + 0.2
			local count = Challenge.progress(packet.challenge, doc.board.pixels, packet.region, packet.mode)
			counter.Text = T(goal.title) .. "  " .. count .. "/" .. goal.target
			counter.TextColor3 = if count == goal.target then Color3.fromHex("05775B") else P.blue
		end
		panel()
		tools()
		done.BackgroundColor3 = if doc.ready then UI.gold else UI.mint
		if doc.request ~= nil then
			doneText.Text = T("동기화 중")
		elseif doc.ready then
			doneText.Text = T("완료 취소")
		else
			local others = app.state.readyCount or 0
			doneText.Text = if app.state.missing or packet.bots
				then T("결과 보기")
				elseif others > 0 then string.format(T("완료 %d/%d"), others, app.state.remaining)
				else T("완료")
		end
	end
	tick()
	return {
		tick = tick,
		cleanup = function()
			unbind()
			disconnect()
			release()
		end,
	}
end
return Drawing
