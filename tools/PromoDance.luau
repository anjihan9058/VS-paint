--!strict
-- Studio Client command for recording the two perspectives of one staged round.
-- Outside the Rojo tree. No remote calls, rewards, account data or stored art.
-- Palette index, brush width (zero = bucket), then paper coordinates in pairs.
local strokes = {
	-- Spoon
	{
		{
			2,
			3,
			56,
			54,
			50,
			53,
			44,
			49,
			40,
			42,
			38,
			33,
			39,
			23,
			43,
			15,
			48,
			10,
			55,
			8,
			61,
			9,
			67,
			13,
			72,
			20,
			74,
			29,
			74,
			36,
			71,
			44,
			67,
			49,
			61,
			53,
			56,
			54,
		},
		{ 2, 3, 50, 26, 50, 30 },
		{ 2, 3, 63, 26, 63, 30 },
		{ 2, 3, 48, 37, 52, 41, 56, 43, 60, 42, 65, 37 },
		{ 9, 3, 43, 34, 48, 34 },
		{ 9, 3, 65, 34, 70, 34 },
		{ 2, 3, 56, 54, 55, 64, 55, 77, 57, 91 },
		{ 2, 3, 57, 91, 48, 99, 41, 109, 37, 115, 29, 113 },
		{ 2, 3, 57, 91, 68, 98, 72, 103, 70, 115, 78, 114 },
		{ 2, 3, 55, 68, 43, 65, 35, 61, 30, 54, 26, 43 },
		{ 2, 3, 26, 43, 22, 41 },
		{ 2, 3, 26, 43, 27, 38 },
		{ 20, 3, 45, 56, 55, 60, 66, 56, 66, 65, 56, 61, 45, 65, 45, 56 },
		{ 20, 0, 48, 60 },
		{ 20, 0, 63, 60 },
		{ 21, 4, 55, 60 },
		{ 20, 3, 13, 35, 13, 16, 26, 12, 26, 30 },
		{ 20, 4, 14, 19, 25, 15 },
		{ 20, 4, 13, 35, 10, 37, 7, 37, 7, 35, 10, 34, 13, 35 },
		{ 20, 4, 26, 30, 23, 32, 20, 32, 20, 30, 23, 29, 26, 30 },
		{ 11, 2, 89, 17, 91, 22, 96, 24, 91, 26, 89, 31, 87, 26, 82, 24, 87, 22, 89, 17 },
		{ 20, 2, 22, 95, 16, 89 },
		{ 21, 2, 20, 101, 11, 99 },
		{ 2, 3, 55, 68, 65, 74, 76, 80, 84, 81, 91, 80, 103, 74, 111, 71, 119, 70, 127, 70 },
		{ 8, 3, 127, 58, 119, 51, 112, 44, 110, 39, 110, 34, 112, 31, 115, 29, 120, 29, 124, 31, 127, 35 },
		{ 8, 0, 119, 40 },
		{ 1, 2, 113, 36, 114, 33, 117, 32 },
	},
	-- Fork
	{
		{ 2, 3, 53, 9, 53, 28, 54, 36, 57, 43, 61, 48, 66, 51, 72, 52, 79, 50, 84, 45, 88, 36, 89, 26, 89, 9 },
		{ 2, 3, 65, 9, 65, 29 },
		{ 2, 3, 77, 9, 77, 29 },
		{ 2, 2, 60, 36, 63, 33, 66, 36 },
		{ 2, 2, 76, 36, 79, 33, 82, 36 },
		{ 2, 3, 67, 41, 71, 44, 75, 41 },
		{ 9, 3, 59, 39, 63, 39 },
		{ 2, 3, 71, 52, 73, 65, 73, 78 },
		{ 2, 3, 61, 96, 60, 102, 58, 116, 50, 116 },
		{ 2, 3, 80, 96, 90, 104, 99, 92, 105, 94 },
		{ 2, 3, 73, 66, 86, 62, 94, 56, 99, 44 },
		{ 2, 3, 99, 44, 98, 39 },
		{ 2, 3, 99, 44, 104, 42 },
		{ 24, 3, 66, 78, 78, 78, 92, 94, 85, 97, 77, 95, 70, 98, 63, 95, 55, 97, 49, 94, 66, 78 },
		{ 24, 0, 67, 89 },
		{ 8, 2, 65, 81, 59, 91 },
		{ 8, 2, 71, 81, 69, 93 },
		{ 8, 2, 77, 81, 83, 92 },
		{ 8, 3, 65, 78, 79, 78 },
		{ 10, 3, 108, 31, 108, 11, 117, 14, 120, 19, 120, 22 },
		{ 10, 4, 108, 31, 104, 33, 101, 33, 101, 30, 104, 29, 108, 30 },
		{ 11, 2, 35, 11, 37, 16, 42, 18, 37, 20, 35, 25, 33, 20, 28, 18, 33, 16, 35, 11 },
		{ 24, 2, 104, 80, 113, 76 },
		{ 8, 2, 106, 86, 116, 86 },
		{ 2, 3, 73, 66, 61, 74, 49, 81, 42, 82, 35, 81, 23, 75, 14, 71, 6, 70, 0, 70 },
		{ 8, 3, 0, 58, 8, 51, 15, 44, 17, 39, 17, 34, 15, 31, 12, 29, 7, 29, 3, 31, 0, 35 },
		{ 8, 0, 8, 40 },
	},
}

-- Lune's preview renderer uses exactly the same inputs as Studio.
if not game then
	return strokes
end
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Run in a local Studio Play client")
local me = game:GetService("Players").LocalPlayer
local gui = me:WaitForChild("PlayerGui")
local client = me.PlayerScripts:WaitForChild("HalfDraw")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Session = require(client.DrawingSession)
local Drawing = require(client.DrawingController)
local Result = require(client.ResultController)
local Ink = require(shared.Ink)
local Math = require(shared.CanvasMath)
local Topics = require(shared.Topics)
local topic = assert(table.find(Topics, "숟가락과 포크의 춤"))

local previous = gui:FindFirstChild("DanceTake")
if previous then
	previous:Destroy()
end
local stage = Instance.new("ScreenGui")
stage.Name = "DanceTake"
stage.DisplayOrder = 200
stage.ScreenInsets = Enum.ScreenInsets.None
stage.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
stage.ResetOnSpawn = false
stage.Parent = gui
local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.Parent = stage
local cue = Instance.new("BindableEvent")
cue.Name = "Cue"
cue.Parent = stage
local app: any = {
	root = root,
	w = math.floor(root.AbsoluteSize.X),
	h = math.floor(root.AbsoluteSize.Y),
	settings = { sound = false, music = false, reduce = false, fallback = false },
	zoomByMode = {},
	totals = { 0, 0, 0 },
	votes = { 0, 0 },
	saved = {},
	reacted = {},
	hidden = {},
	played = {},
	tint = function(_, default)
		return default
	end,
	toast = function(message)
		stage:SetAttribute("Note", message)
	end,
	confirm = function() end,
	render = function() end,
	send = function() end,
}

local function at(x: number, y: number): number
	return math.round(y) * 128 + math.round(x)
end

local function take(slot: number, seconds: number, scene: any): buffer
	local packet = {
		id = "dance",
		state = "Drawing",
		mode = 2,
		region = slot,
		challenge = 1,
		topicId = topic,
		deadline = workspace:GetServerTimeNow() + 60,
		rights = {},
		remaining = 2,
		readyCount = 0,
	}
	local doc: any
	doc = Session.new(packet, function(event, _, seq)
		if event == "StrokeBatch" then
			doc.ack(seq, "")
		end
	end, app.toast)
	app.doc, app.state = doc, packet
	local paths = strokes[slot]
	local weight = 0
	local operations = {}
	-- Move the tip at a fixed speed along each edge, with a brief lift between paths.
	for _, line in ipairs(paths) do
		local color, width, x, y = line[1], line[2], line[3], line[4]
		table.insert(operations, { t = weight, action = "start", color = color, size = width, point = at(x, y) })
		for i = 5, #line, 2 do
			local dx, dy = line[i] - x, line[i + 1] - y
			local length = math.sqrt(dx * dx + dy * dy)
			local n = math.ceil(length / 3)
			for j = 1, n do
				weight += length / n
				table.insert(operations, { t = weight, action = "drag", point = at(x + dx * j / n, y + dy * j / n) })
			end
			x, y = line[i], line[i + 1]
		end
		weight += 2
		table.insert(operations, { t = weight, action = "finish" })
		weight += 5
	end
	local drawing = Drawing.mount(app)
	scene.view = drawing
	local tip = root:FindFirstChild("Cursor", true) :: Frame
	if tip then
		for _, v in ipairs(tip:GetDescendants()) do
			if v:IsA("UICorner") then
				v.CornerRadius = UDim.new(0.5, 0)
			end
		end
	end
	local paper = root:FindFirstChild("PaperWindow", true) :: Frame
	stage:SetAttribute("Paper", tostring(paper.AbsolutePosition) .. " / " .. tostring(paper.AbsoluteSize))
	local start = os.clock()
	local index = 1
	stage:SetAttribute("Part", slot)
	while stage.Parent do
		local t = if seconds == 0 then 1 else math.clamp((os.clock() - start) / seconds, 0, 1)
		while operations[index] and operations[index].t <= t * weight do
			local op = operations[index]
			if op.action == "finish" then
				doc.finish()
			else
				if op.action == "start" then
					doc.select(if op.size == 0 then "fill" else "pen")
					doc.setColor(Ink.palette[op.color])
					if op.size > 0 then
						doc.resize(op.size)
					end
					doc.start(op.point)
				else
					doc.drag(op.point)
				end
				if tip then
					tip.AnchorPoint = Vector2.new(0.5, 0.5)
					tip.Position = UDim2.fromScale((op.point % 128 + 0.5) / 128, (op.point // 128 + 0.5) / 128)
					tip.Size = UDim2.fromScale(5 / 128, 5 / 128)
					tip.Visible = true
				end
			end
			index += 1
		end
		packet.deadline = workspace:GetServerTimeNow() + math.max(1, 60 - 59 * t)
		drawing.tick()
		if t >= 1 then
			break
		end
		run.RenderStepped:Wait()
	end
	if tip then
		tip.Visible = false
	end
	return doc.board.pixels
end

local scene: any = {}
local function clear()
	if scene.view and scene.view.cleanup then
		scene.view.cleanup()
	end
	scene.view = nil
	root:ClearAllChildren()
end
local function play(seconds: number, hold: number)
	local pieces = {}
	for slot = 1, 2 do
		clear()
		pieces[slot] = take(slot, seconds, scene)
		if not stage.Parent then
			return
		end
		task.wait(hold)
	end
	clear()
	local pixels = Math.compose(2, pieces)
	stage:SetAttribute("Part", 3)
	app.state = {
		state = "Reveal",
		id = "dance",
		mode = 2,
		challenge = 1,
		topicId = topic,
		pixels = pixels,
		labels = { "숟가락", "포크" },
		participants = { 0, 0 },
		deadline = workspace:GetServerTimeNow() + 15,
		achieved = true,
		team = true,
	}
	app.played = {}
	scene.view = Result.mount(app)
	local start = os.clock()
	while stage.Parent and os.clock() - start < 4.5 do
		run.RenderStepped:Wait()
		if scene.view then
			scene.view.tick()
		end
	end
	stage:SetAttribute("Part", 4)
end
stage.Destroying:Connect(clear)
local running = false
cue.Event:Connect(function(seconds, hold)
	if running then
		return
	end
	running = true
	local ok, reason = pcall(play, seconds or 7, hold or 0.7)
	if not ok and stage.Parent then
		stage:SetAttribute("Error", tostring(reason))
	end
	running = false
end)
-- Fire the cue once the recorder is active. Destroy DanceTake when finished.
return { app.w, app.h }
