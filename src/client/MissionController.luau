--!strict
-- Today's missions: a strip in the plaza and the page with every reward.
local Missions = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").Missions)
local UI = require(script.Parent.UI)
local Effects = require(script.Parent.Effects)
local Page = {}

local function coin(parent: Instance, x: number, y: number, size: number)
	local disc = UI.box(parent, x, y, size, size, UI.gold, size / 2)
	UI.outline(disc, 1.5)
	UI.mark(disc, "star", size * 0.2, size * 0.2, size * 0.6)
end

local function progress(parent: Instance, x: number, y: number, w: number, h: number, have: number, goal: number)
	local track = UI.box(parent, x, y, w, h, UI.faint, h / 2)
	if have > 0 then
		UI.box(track, 0, 0, math.max(h, w * math.min(1, have / goal)), h, UI.pink, h / 2)
	end
end

-- One line above the play buttons. Everything collected leaves no strip.
function Page.strip(app: any, x: number, y: number, w: number): boolean
	local today = app.profile and app.profile.missions
	local mission = Missions.current(today)
	if not mission then
		return false
	end
	local entry = today[mission.id]
	local ready = Missions.ready(mission, entry)
	local strip = UI.button(app.root, "", x, y, w, 44, if ready then UI.gold else UI.paper, function()
		app.open("missions")
	end)
	strip.Name = "Mission"
	local tag = UI.box(strip, 7, 9, 46, 23, if ready then UI.ink else UI.orange, 12)
	UI.text(tag, "미션", 3, 0, 40, 23, 13, if ready then UI.white else UI.ink)
	UI.text(strip, mission.label, 61, 0, w - 135, 40, 16, nil, true)
	if ready then
		UI.text(strip, "받기!", w - 68, 0, 54, 40, 17)
		UI.dot(strip, w - 16, -4)
	else
		UI.text(strip, string.format("%d / %d", entry.count, mission.goal), w - 68, 0, 54, 40, 15, UI.muted)
	end
	return true
end

function Page.mount(app: any): any
	local today = app.profile.missions
	local rows = #Missions.list
	local panel, w, h = UI.modal(app, "오늘의 미션", 500, 104 + rows * 88, app.close)
	local shelf = UI.scroll(panel, 10, 68, w - 20, h - 102, rows * 88)
	local room = w - 32
	for i, mission in ipairs(Missions.list) do
		local entry = today[mission.id]
		local ready = Missions.ready(mission, entry)
		local card = UI.box(shelf, 4, (i - 1) * 88 + 4, room, 78, if entry.claimed then UI.warm else UI.white, 18)
		card.Name = mission.id
		UI.outline(card, 2, if ready then UI.pink else UI.line)
		local badge = UI.box(card, 11, 13, 52, 52, Color3.fromHex(mission.tint), 16)
		UI.mark(badge, mission.mark, 13, 13, 26)
		local side = 92
		local textW = room - 74 - side - 16
		UI.text(card, mission.label, 74, 9, textW, 25, 17, nil, true)
		UI.text(card, mission.hint, 74, 33, textW, 18, 13, UI.muted, true)
		progress(card, 74, 57, textW - 42, 10, entry.count, mission.goal)
		UI.text(card, entry.count .. "/" .. mission.goal, 74 + textW - 38, 51, 38, 20, 13, UI.muted)
		local x = room - side - 9
		if ready then
			local claim: TextButton
			local sent = false
			claim = UI.button(card, "", x, 16, side, 46, UI.pink, function()
				if sent then
					return
				end
				sent = true
				app.send("Claim", mission.id)
				if not app.settings.reduce then
					-- The page is rebuilt when the coins arrive, so the stars live one level above it.
					local at = claim.AbsolutePosition - app.root.AbsolutePosition
					Effects.burst(app.root.Parent, at.X + side / 2, at.Y + 20, 10, 90)
				end
			end)
			claim.Name = "Claim"
			coin(claim, 13, 9, 24)
			UI.text(claim, "받기", 42, 0, side - 52, 41, 18, UI.white, true)
			UI.dot(claim, side - 14, -4)
		elseif entry.claimed then
			UI.mark(card, "done", x + side / 2 - 12, 14, 24, UI.leaf)
			UI.text(card, "받았어요", x, 42, side, 22, 14, UI.muted)
		else
			local prize = UI.box(card, x, 19, side, 40, UI.warm, 20)
			coin(prize, 11, 8, 24)
			UI.text(prize, "+" .. mission.coins, 38, 0, side - 48, 40, 18, nil, true)
		end
	end
	UI.text(panel, "매일 밤 12시(한국 시간)에 새 미션이 열려요.", 10, h - 30, w - 20, 22, 13, UI.muted)
	return nil
end

return Page
