--!strict
local T = require(script.Parent.Locale).text
-- What happens around the quiz board besides the drawing: people at their desks move, hold up their answers,
-- the winners cheer on the stage, and the ranking comes up. All of it is local to each screen.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Place = require(Shared.QuizPlaza)
local Topics = require(script.Parent.Locale).topics
local Effects = require(script.Parent.Effects)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)
local Show = {}
local P = Config.QuizPlaza
local V, C = Vector3.new, CFrame.new
local rad = math.rad

type Friend = {
	head: BasePart,
	torso: BasePart?,
	parts: { { part: BasePart, at: CFrame, limb: string } },
	-- Where the head turns to and where it is now: up, sideways, tilt. `pen` is how much they are writing.
	aim: Vector3,
	pose: Vector3,
	pen: number,
	writes: boolean,
	next: number,
}
type Sign = { model: Model, at: CFrame, parts: { { part: BasePart, at: CFrame } }, x: number, z: number, delay: number }

local friends: { [number]: Friend } = {}
local signs: { Sign } = {}
local cast: { { model: Model, at: CFrame, friend: boolean, delay: number, pace: number } } = {}
local set: Model? = nil
local token = ""
local staged = false
local best: Sign? = nil
local rng = Random.new()
-- Faces next to the names of those who have no profile picture: skin and hair.
local looks = { { "FFD9A8", "5A3A2E" }, { "FFE0C2", "3B2A4A" }, { "FFDCC0", "F0A54A" } }
local base = C(Place.x, 0, Place.z) * CFrame.Angles(0, rad(Place.yaw), 0)
-- Winners stand before the drawing, which is left of the middle once the answer is out.
local spotlight = -12
Show.medals = { UI.gold, Color3.fromHex("D7DCEA"), Color3.fromHex("F0A873") }

function Show.friend(index: number, head: BasePart)
	local plate = head:FindFirstChild("BotName")
	local label = plate and plate:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = T(label.Text)
	end
	friends[index] = { head = head, torso = nil, parts = {}, aim = V(), pose = V(), pen = 0, writes = false, next = 0 }
end

-- Those who fill a seat have a name in both languages. Everybody else's name stays as it is.
function Show.name(line: any): string
	return if line.id < 0 then T(line.name) else line.name
end

-- Where somebody's score floats: over their head, whoever they are.
function Show.head(id: number): BasePart?
	if id < 0 then
		local friend = friends[-id]
		return friend and friend.head
	end
	local p = Players:GetPlayerByUserId(id)
	local top = p and p.Character and p.Character:FindFirstChild("Head")
	return if top and top:IsA("BasePart") then top else nil
end

-- Seconds into the show after a question, and which part of it that is.
function Show.part(q: any): (string, number)
	if not q or q.phase ~= "result" then
		return "", 0
	end
	local t = q.duration - (q.deadline - workspace:GetServerTimeNow())
	if t < P.Reveal then
		return "reveal", t
	elseif q.duration > P.Missed and t < P.Reveal + P.Stage then
		return "stage", t - P.Reveal
	end
	return "rank", t - P.Reveal - (if q.duration > P.Missed then P.Stage else 0)
end

local function block(parent: Instance, name: string, size: Vector3, color: Color3, clear: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = clear or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function clear()
	if set then
		set:Destroy()
		set = nil
	end
	table.clear(signs)
	table.clear(cast)
	staged, best = false, nil
end

-- One answer board on a desk. Right answers are spelled out. Everybody else's words stay their own, so theirs
-- shows how close it was, and only you can read what you wrote yourself.
local function sign(parent: Model, q: any, line: any, desk: number, delay: number)
	local spot = Place.desks[desk]
	local mine = line.id == Players.LocalPlayer.UserId
	local color = if line.place then Show.medals[line.place] or UI.mint else UI.white
	local model = Instance.new("Model")
	model.Name = "QuizSign"
	local at = base * C(spot.x, 0, spot.z) * CFrame.Angles(0, -rad(Place.turn(desk)), 0)
	-- On the front edge of the desk, leaning back a little, with the face of its owner above it.
	at *= C(0, 4.72, -4.7) * CFrame.Angles(rad(9), 0, 0)
	local back = block(model, "QuizSignFrame", V(5.9, 2, 0.16), UI.ink)
	local sheet = block(model, "QuizSignSheet", V(5.6, 1.7, 0.2), color)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "QuizSignText"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0
	gui.Parent = sheet
	local w, h = 336, 102
	local words = if line.place then Topics[q.answer] elseif mine and q.sent then q.sent else nil
	if words then
		local text = UI.text(gui, words, 8, 5, w - 16, h - 38, 44)
		text.AutoLocalize = false
		UI.wrap(text, if (utf8.len(words) or 0) > 9 then 27 else 44)
		local tone = if line.place then UI.ink else UI.ink2
		UI.text(gui, if line.place then T("정답!") else (line.near or 0) .. "%", 10, h - 36, w - 20, 32, 25, tone)
	elseif line.near then
		UI.text(gui, line.near .. "%", 10, 4, w - 20, h - 38, 54)
		local note = if line.near >= P.CloseNear then T("아깝다!") else T("땡!")
		UI.text(gui, note, 10, h - 37, w - 20, 32, 25, UI.ink2)
	else
		UI.text(gui, "...", 10, 10, w - 20, h - 34, 60, UI.muted)
	end
	model.Parent = parent
	table.insert(signs, {
		model = model,
		at = at,
		parts = { { part = back, at = C(0, 0, 0.05) }, { part = sheet, at = C() } },
		x = spot.x,
		z = spot.z,
		delay = delay,
	})
end

-- Tags say what an object is to other parts of the game, and copies carry them along.
local function untag(copy: Model)
	for _, object in ipairs(copy:GetDescendants()) do
		for _, tag in ipairs(CollectionService:GetTags(object)) do
			CollectionService:RemoveTag(object, tag)
		end
	end
end

-- A copy of somebody who got it, standing up. Somebody whose avatar is still loading is left out.
local function double(id: number): (Model?, number)
	if id < 0 then
		local friend = friends[-id]
		local model = friend and friend.head.Parent
		if not model or not model:IsA("Model") then
			return nil, 0
		end
		local copy = model:Clone()
		untag(copy)
		local torso = copy:FindFirstChild("Torso")
		if not torso or not torso:IsA("BasePart") then
			copy:Destroy()
			return nil, 0
		end
		-- The one at the desk sits. This one stands with both arms up.
		local middle = torso.CFrame
		for _, p in ipairs(copy:GetDescendants()) do
			if not p:IsA("BasePart") then
				continue
			end
			local limb = p:GetAttribute("Limb")
			local side = if middle:PointToObjectSpace(p.Position).X > 0 then 1 else -1
			if p.Name == "Leg" then
				p.CFrame = middle * C(side * 0.5, -1.85, 0) * CFrame.Angles(rad(90), 0, 0)
			elseif p.Name == "Shoe" then
				p.CFrame = middle * C(side * 0.5, -2.9, 0) * CFrame.Angles(rad(90), 0, 0)
			elseif limb == "Left" or limb == "Right" then
				if p.Name == "Arm" then
					p.CFrame = middle
						* C(side * 1.62, 1.1, 0)
						* CFrame.Angles(rad(90), 0, 0)
						* CFrame.Angles(0, rad(side * -10), 0)
				elseif p.Name == "Hand" then
					p.CFrame = middle * C(side * 1.82, 2.25, 0) * CFrame.Angles(rad(90), 0, 0)
				else
					p.Transparency = 1
				end
			end
		end
		local plate = copy:FindFirstChild("BotName", true)
		if plate then
			plate:Destroy()
		end
		copy.WorldPivot = middle
		return copy, 3.15
	end
	local p = Players:GetPlayerByUserId(id)
	local character = p and p.Character
	if not character then
		return nil, 0
	end
	local before = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = before
	local root = copy and copy:FindFirstChild("HumanoidRootPart")
	local human = copy and copy:FindFirstChildOfClass("Humanoid")
	if not copy or not root or not root:IsA("BasePart") or not human then
		return nil, 0
	end
	for _, object in ipairs(copy:GetDescendants()) do
		if object:IsA("LuaSourceContainer") or object:IsA("LayerCollector") or object:IsA("Sound") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored = object == root
			object.CanCollide = false
			object.CanTouch = false
			object.CanQuery = false
		end
	end
	untag(copy)
	human.EvaluateStateMachine = false
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local r6 = human.RigType == Enum.HumanoidRigType.R6
	copy.PrimaryPart = root
	task.defer(function()
		-- Roblox's own cheer.
		local animator = human:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = human
		local clip = Instance.new("Animation")
		clip.AnimationId = if r6 then "rbxassetid://129423030" else "rbxassetid://507770677"
		local played, track = pcall(function()
			return (animator :: Animator):LoadAnimation(clip)
		end)
		if played and track then
			track.Looped = true
			track:Play()
		end
	end)
	return copy, if r6 then root.Size.Y * 1.5 else human.HipHeight + root.Size.Y / 2
end

local function winners(q: any): { any }
	local list = {}
	for _, line in ipairs(q.scores) do
		if line.place and #list < 4 then
			table.insert(list, line)
		end
	end
	return list
end

-- The first in the middle, the others beside them, each in a spotlight in front of the drawing.
local function theatre(q: any)
	local holder = set
	if not holder then
		return
	end
	local list = winners(q)
	for i, line in ipairs(list) do
		local x = math.floor(i / 2) * 5 * (if i % 2 == 0 then -1 else 1) + (if #list % 2 == 0 then 2.5 else 0)
		local floor = base * C(x + spotlight, 1.7, Place.board.z + 2.4)
		local color = Show.medals[line.place] or UI.mint
		-- Pale and a little narrower than the step: clothes keep their colors, and the two sides do not flicker.
		local light = block(holder, "QuizSpot", V(17, 4.2, 4.2), color:Lerp(UI.white, 0.5), 0.9)
		light.Shape = Enum.PartType.Cylinder
		light.Material = Enum.Material.Neon
		light.CFrame = floor * C(0, 8.5, 0) * CFrame.Angles(0, 0, rad(90))
		local step = block(holder, "QuizPodium", V(if i == 1 then 1.3 else 0.5, 4.6, 4.6), color)
		step.Shape = Enum.PartType.Cylinder
		step.CFrame = floor * C(0, step.Size.X / 2, 0) * CFrame.Angles(0, 0, rad(90))
		local ok, model, tall = pcall(double, line.id)
		if ok and model then
			local top = floor * C(0, step.Size.X + tall, 0) * CFrame.Angles(0, math.pi, 0)
			model:PivotTo(top)
			model.Parent = holder
			table.insert(
				cast,
				{ model = model, at = top, friend = line.id < 0, delay = i * 1.3, pace = rng:NextNumber(4, 6.4) }
			)
		end
		local tag = Instance.new("BillboardGui")
		tag.Name = "QuizWinnerName"
		tag.Size = UDim2.fromOffset(92, 30)
		tag.AlwaysOnTop = true
		tag.LightInfluence = 0
		tag.Adornee = step
		tag.StudsOffsetWorldSpace = V(0, step.Size.X / 2 + 7.3, 0)
		local pill = UI.box(tag, 3, 3, 86, 24, color, 12)
		UI.outline(pill, 2.5)
		local mine = line.id == Players.LocalPlayer.UserId
		UI.text(pill, T("%d등 "):format(line.place) .. (if mine then T("나") else Show.name(line)), 5, 0, 76, 24, 15)
		tag.Parent = holder
	end
end

local function begin(q: any)
	clear()
	local holder = Instance.new("Model")
	holder.Name = "QuizShow"
	set = holder
	local used = {}
	for i, line in ipairs(q.scores) do
		local head = Show.head(line.id)
		local desk = if head then Place.desk(head.Position.X, head.Position.Z) else 0
		if desk > 0 and not used[desk] then
			used[desk] = true
			sign(holder, q, line, desk, 0.35 + (desk * 5 % 8) * 0.07)
			if i == 1 and line.place then
				best = signs[#signs]
			end
		end
	end
	holder.Parent = workspace
	Sound.play("slide")
end

local function pieces(friend: Friend): boolean
	if #friend.parts > 0 then
		return true
	end
	local model = friend.head.Parent
	local torso = model and model:FindFirstChild("Torso")
	if not model or not torso or not torso:IsA("BasePart") then
		return false
	end
	friend.torso = torso
	for _, p in ipairs(model:GetDescendants()) do
		local limb = p:GetAttribute("Limb")
		if p:IsA("BasePart") and type(limb) == "string" then
			table.insert(friend.parts, { part = p, at = torso.CFrame:ToObjectSpace(p.CFrame), limb = limb })
		end
	end
	return #friend.parts > 0
end

local neck, shoulder = C(0, 1.1, 0), { Left = C(-1.4, 0.7, 0), Right = C(1.4, 0.7, 0) }

-- People at a desk glance at the drawing, at each other and at their paper, for as long as they feel like,
-- and write in short bursts. Everybody does it at their own moments.
local function fidget(q: any, now: number, step: number, parts: { BasePart }, frames: { CFrame })
	local thinking = q ~= nil and q.phase == "question"
	for _, friend in pairs(friends) do
		if friend.head.Position.Y < -20 or not pieces(friend) then
			continue
		end
		if now > friend.next then
			local dice = rng:NextNumber()
			friend.writes = thinking and not friend.writes and dice < 0.45
			if friend.writes then
				friend.aim = V(-0.34, rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.05, 0.05))
				friend.next = now + rng:NextNumber(0.7, 2.6)
			elseif dice > 0.82 then
				-- A look at whoever sits beside them.
				friend.aim =
					V(rng:NextNumber(-0.05, 0.05), (if dice > 0.91 then 1 else -1) * rng:NextNumber(0.5, 0.95), 0)
				friend.next = now + rng:NextNumber(0.5, 1.4)
			else
				friend.aim = V(rng:NextNumber(0.02, 0.2), rng:NextNumber(-0.16, 0.16), rng:NextNumber(-0.09, 0.09))
				friend.next = now + rng:NextNumber(1, 5)
			end
		end
		friend.pose = friend.pose:Lerp(friend.aim, 1 - math.exp(-9 * step))
		friend.pen += ((if friend.writes then 1 else 0) - friend.pen) * (1 - math.exp(-10 * step))
		local torso = (friend.torso :: BasePart).CFrame
		local top = torso * neck * CFrame.Angles(friend.pose.X, friend.pose.Y, friend.pose.Z) * neck:Inverse()
		-- Two uneven strokes on top of each other, as a hand makes them.
		local stroke = friend.pen * (math.sin(now * 13) * 0.6 + math.sin(now * 7.3) * 0.4)
		for _, item in ipairs(friend.parts) do
			local at = top
			if item.limb == "Right" then
				local joint = shoulder.Right
				at = torso
					* joint
					* CFrame.Angles(friend.pen * -0.08 + stroke * 0.03, stroke * 0.06, 0)
					* joint:Inverse()
			elseif item.limb == "Left" then
				at = torso
			end
			table.insert(parts, item.part)
			table.insert(frames, at * item.at)
		end
	end
end

local last = 0
-- Every frame while somebody is close enough to see it.
function Show.step(app: any, near: boolean)
	local q = app.quizBoard
	local now = os.clock()
	local result = q ~= nil and q.phase == "result" and near
	if not result then
		if set then
			clear()
		end
		token = ""
	elseif token ~= q.token then
		token = q.token
		begin(q)
	end
	if not near then
		return
	end
	local parts, frames = {}, {}
	local part, t = Show.part(q)
	if part == "stage" and not staged then
		staged = true
		theatre(q)
		Sound.play("win")
	elseif part == "rank" and set and #cast > 0 then
		-- They go on cheering behind the ranking, without their names.
		for _, tag in ipairs(set:GetChildren()) do
			if tag:IsA("BillboardGui") then
				tag:Destroy()
			end
		end
	end
	for _, item in ipairs(signs) do
		-- Up from behind the desk, one after the other.
		local up = if app.settings.reduce or part ~= "reveal" then 1 else math.clamp((t - item.delay) / 0.3, 0, 1)
		local rise = 1 - (1 - up) ^ 3 * (1 - 0.6 * up)
		for _, piece in ipairs(item.parts) do
			table.insert(parts, piece.part)
			table.insert(frames, item.at * C(0, (rise - 1) * 3.4, (1 - rise) * 0.9) * piece.at)
		end
	end
	-- Thirty times a second is plenty for this.
	if now - last > 1 / 30 and not app.settings.reduce then
		local step = math.min(now - last, 0.2)
		last = now
		fidget(q, now, step, parts, frames)
		for _, star in ipairs(cast) do
			local hop = math.abs(math.sin(now * star.pace + star.delay)) * (if star.friend then 0.75 else 0.3)
			star.model:PivotTo(star.at * C(0, hop, 0))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function world(x: number, y: number, z: number): Vector3
	return (base * C(x, y, z)).Position
end

-- The camera of the show, high enough to see faces over the boards: along the desks and close to whoever was first, then the winners on the stage.
-- Nothing for the ranking, which comes over the usual view. For a field of view of 70 degrees.
function Show.camera(q: any, aspect: number): (string, Vector3?, Vector3?)
	local part, t = Show.part(q)
	local half = math.tan(rad(35)) * aspect
	if part == "stage" then
		local n = math.max(1, #winners(q))
		local far = math.max(if aspect < 1 then 19 else 16, (n * 2.5 + 0.6) / half)
		local up = if aspect < 1 then 4.7 else 6.6
		return part, world(spotlight, up + 1.5, Place.board.z + 2.4 + far), world(spotlight, up, Place.board.z)
	elseif part == "reveal" and #signs > 0 then
		local left, right = 99, -99
		for _, item in ipairs(signs) do
			left, right = math.min(left, item.x), math.max(right, item.x)
		end
		-- Upright screens see two desks at a time, so there the view glides along them.
		local room = math.max(0, (right - left) / 2 + 3.5 - 25 * half)
		local middle = (left + right) / 2
		local way = if best and best.x < middle then -1 else 1
		local glide = math.clamp((t - 0.3) / 1.7, 0, 1)
		glide = glide * glide * (3 - 2 * glide)
		local x = middle + room * way * (glide * 2 - 1)
		if best and t > 2.1 then
			return part, world(best.x * 0.92, 11.4, best.z - 14), world(best.x, 5, best.z - 2)
		end
		return part, world(x * 0.85, 13.5, -17), world(x, 3.6, 13)
	end
	return "rank", nil, nil
end

-- A round picture of somebody: their Roblox headshot, or a drawn face.
function Show.face(parent: Instance, id: number, x: number, y: number, size: number)
	if id > 0 then
		UI.outline(UI.portrait(parent, id, x, y, size), 2)
		return
	end
	local look = looks[-id] or looks[1]
	local back = UI.box(parent, x, y, size, size, Color3.fromHex(look[2]), size / 2)
	UI.outline(back, 2)
	local skin = UI.box(back, size * 0.16, size * 0.3, size * 0.68, size * 0.6, Color3.fromHex(look[1]), size * 0.24)
	for _, side in ipairs({ 0.2, 0.62 }) do
		UI.box(skin, size * 0.68 * side, size * 0.18, size * 0.11, size * 0.17, UI.ink, size * 0.05)
	end
	UI.box(skin, size * 0.24, size * 0.42, size * 0.2, size * 0.06, UI.ink, size * 0.03)
end

-- Who has sent an answer in so far, with a check on each picture. `x` to `x + w`, right-aligned.
function Show.turnedIn(parent: Instance, x: number, y: number, w: number): (scores: any) -> ()
	local holder = UI.box(parent, x, y, w, 40, nil)
	local shown = ""
	return function(scores: any)
		local list, key = {}, ""
		for _, line in ipairs(scores) do
			if line.near or line.place then
				table.insert(list, line)
				key ..= line.id .. (if line.place then "!" else "") .. ","
			end
		end
		if key == shown then
			return
		end
		shown = key
		holder:ClearAllChildren()
		local fits = math.max(1, math.floor(w / 40))
		local n = math.min(#list, fits)
		for i = 1, n do
			local line = list[i]
			local at = w - (n - i + 1) * 40 + 3
			Show.face(holder, line.id, at, 3, 32)
			local dot = UI.box(holder, at + 18, 21, 17, 17, if line.place then UI.gold else UI.mint, 9)
			UI.outline(dot, 2)
			UI.text(dot, if line.place then "!" else "✓", 0, 0, 17, 17, 12)
		end
	end
end

-- A face in the style of the game, drawn from plain shapes: laughing, crying or wondering.
function Show.mood(parent: Instance, index: number, x: number, y: number, size: number)
	local face = UI.box(parent, x, y, size, size, UI.gold, size / 2)
	UI.outline(face, math.max(2, size * 0.07))
	local function dash(cx: number, cy: number, w: number, h: number, turn: number, color: Color3?)
		local bar =
			UI.box(face, size * (cx - w / 2), size * (cy - h / 2), size * w, size * h, color or UI.ink, size * h / 2)
		bar.Rotation = turn
	end
	if index == 1 then
		-- Eyes squeezed shut and a wide open mouth.
		UI.box(face, size * 0.25, size * 0.4, size * 0.5, size * 0.42, UI.ink, size * 0.21)
		UI.box(face, size * 0.35, size * 0.69, size * 0.3, size * 0.1, UI.coral, size * 0.05)
		UI.box(face, size * 0.2, size * 0.38, size * 0.6, size * 0.17, UI.gold)
		for _, side in ipairs({ -1, 1 }) do
			dash(0.5 + side * 0.23, 0.32, 0.22, 0.08, side * -26)
			dash(0.5 + side * 0.23, 0.42, 0.22, 0.08, side * 26)
		end
	elseif index == 2 then
		-- Streams of tears.
		for _, side in ipairs({ -1, 1 }) do
			UI.box(face, size * (0.5 + side * 0.23 - 0.07), size * 0.43, size * 0.14, size * 0.44, UI.sky, size * 0.05)
			dash(0.5 + side * 0.23, 0.42, 0.24, 0.075, side * 12)
		end
		UI.box(face, size * 0.4, size * 0.6, size * 0.2, size * 0.2, UI.ink, size * 0.1)
	else
		-- One eyebrow up, mouth to the side.
		dash(0.3, 0.45, 0.11, 0.15, 0)
		dash(0.68, 0.45, 0.11, 0.15, 0)
		dash(0.28, 0.3, 0.22, 0.07, 6)
		dash(0.7, 0.23, 0.22, 0.07, -16)
		dash(0.56, 0.7, 0.26, 0.075, -12)
	end
end

-- The three faces to react with. Pressing one shows it to everybody around.
function Show.reactions(app: any, parent: Instance, x: number, y: number, across: boolean)
	for i = 1, Place.faces do
		local dx, dy = if across then (i - 1) * 48 else 0, if across then 0 else (i - 1) * 48
		local button = UI.button(parent, "", x + dx, y + dy, 44, 44, UI.white, function()
			app.send("QuizPlaza", "react", i)
		end)
		button.Name = "React" .. i
		local round = button:FindFirstChildOfClass("UICorner")
		if round then
			round.CornerRadius = UDim.new(0, 22)
		end
		Show.mood(button, i, 7, 6, 30)
	end
end

-- Somebody's face over their head, and for people whose head is out of view a line at the side.
function Show.react(app: any, parent: Instance?, id: number, name: string, index: number)
	local head = Show.head(id)
	if app.state.state ~= "Lobby" then
		return
	end
	if head and parent then
		local gui = Instance.new("BillboardGui")
		gui.Name = "QuizReact"
		gui.Adornee = head
		gui.Size = UDim2.fromOffset(56, 56)
		gui.StudsOffsetWorldSpace = V(0, 4.6, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 130
		gui.ResetOnSpawn = false
		local bubble = UI.box(gui, 5, 5, 46, 46, UI.white, 23)
		UI.outline(bubble, 2.5)
		Show.mood(bubble, index, 6, 6, 34)
		gui.Parent = parent
		if not app.settings.reduce then
			Effects.pop(bubble, 0.4)
		end
		task.delay(2.2, function()
			gui:Destroy()
		end)
	end
	local tray = app.quizTray
	if tray and tray.Parent then
		tray:ClearAllChildren()
		local who = if id == Players.LocalPlayer.UserId then T("나") elseif id < 0 then T(name) else name
		local w = math.min(tray.Size.X.Offset, UI.lineWidth(who, 16) + 56)
		local pill = UI.box(tray, tray.Size.X.Offset - w, 0, w, 32, UI.white, 16)
		UI.outline(pill, 2.5)
		UI.text(pill, who, 12, 0, w - 50, 32, 16)
		Show.mood(pill, index, w - 34, 4, 24)
		if not app.settings.reduce then
			Effects.pop(pill, 0.7)
		end
		task.delay(2.2, function()
			pill:Destroy()
		end)
	end
end

-- After a while somebody at a desk may feel like reacting too.
function Show.chatter(app: any, parent: Instance?)
	local q = app.quizBoard
	if not q or q.phase ~= "result" then
		return
	end
	for _, line in ipairs(q.scores) do
		if line.id < 0 and rng:NextInteger(1, 100) <= 28 then
			local index = if line.place then 1 elseif (line.near or 0) >= P.CloseNear then 2 else rng:NextInteger(1, 3)
			task.delay(rng:NextNumber(0.6, 6), function()
				if app.quizBoard == q then
					Show.react(app, parent, line.id, line.name, index)
				end
			end)
		end
	end
end

-- Big letters across the top.
local function banner(
	parent: Instance,
	value: string,
	x: number,
	y: number,
	w: number,
	size: number,
	color: Color3
): TextLabel
	local label = UI.text(parent, value, x, y, w, size * 1.35, size, color)
	UI.sticker(label, 4)
	return label
end

local function ranking(app: any, q: any, layer: Frame, foot: number, rise: number)
	local list = table.clone(q.scores)
	local me = Players.LocalPlayer.UserId
	-- Where everybody stood before this question, to move them from there.
	local function order(value: (any) -> number): { [number]: number }
		table.sort(list, function(a, b)
			if value(a) ~= value(b) then
				return value(a) > value(b)
			end
			return a.id > b.id
		end)
		local at = {}
		for i, line in ipairs(list) do
			local ahead = list[i - 1]
			at[line.id] = if ahead and value(ahead) == value(line) then at[ahead.id] else i
		end
		return at
	end
	local before = order(function(line)
		return (line.total or 0) - (line.gain or 0)
	end)
	local from = {}
	for i, line in ipairs(list) do
		from[line.id] = i
	end
	local after = order(function(line)
		return line.total or 0
	end)
	local dim = UI.box(layer, -100, -100, app.w + 200, app.h + 200, UI.ink)
	dim.BackgroundTransparency = 0.45
	local tall = app.h > app.w
	local w = math.min(app.w - 20, if tall then 370 else 440)
	local top = if tall then 40 else 24 - math.min(rise, 30)
	local space = foot - top - 10
	-- Without winners there was no stage to show the answer on, and this card covers the board. So it says it itself.
	local missed = not (q.scores[1] and q.scores[1].place)
	local head = if missed then 114 else 80
	local row = math.clamp(math.floor((space - head - 6) / math.max(4, #list)), 26, 44)
	local fits = math.max(1, math.min(#list, math.floor((space - head - 6) / row)))
	local h = head + 6 + fits * row
	if tall then
		top = math.max(top, math.floor((foot - h) * 0.42))
	end
	local card = UI.card(layer, (app.w - w) / 2, top, w, h, UI.paper, 20)
	local title = UI.box(card, w / 2 - 96, -18, 192, 38, UI.coral, 14)
	UI.outline(title, 3)
	UI.text(title, T("%d라운드 결과"):format(q.round), 6, 0, 180, 38, 23, UI.white)
	if missed then
		local pill = UI.box(card, 12, 24, w - 24, 32, UI.ink, 12)
		local answer = UI.text(pill, T("정답은 ") .. Topics[q.answer], 8, 0, w - 40, 32, 20, UI.gold)
		answer.AutoLocalize = false
	end
	local line1 = head - 56
	if after[me] then
		UI.text(card, T("내 순위"), w / 2 - 92, line1, 88, 32, 20)
		UI.text(card, T("%d위"):format(after[me]), w / 2 + 2, line1 - 2, 80, 36, 31, Color3.fromHex("E4572E"), true)
	else
		UI.text(card, T("지금 순위"), 10, line1, w - 20, 32, 21)
	end
	local gainX, totalX = w - 150, w - 76
	for _, cell in ipairs({
		{ T("순위"), 8, 44 },
		{ T("플레이어"), 60, 80 },
		{ T("획득"), gainX, 66 },
		{ T("누적"), totalX, 66 },
	}) do
		UI.text(card, cell[1] :: string, cell[2] :: number, head - 22, cell[3] :: number, 20, 14, UI.muted)
	end
	-- The last line is yours when you are further down.
	local seen = {}
	for i = 1, fits do
		seen[i] = list[i]
	end
	for i = fits + 1, #list do
		if list[i].id == me then
			seen[fits] = list[i]
		end
	end
	local rows = {}
	for i, line in ipairs(seen) do
		local mine = line.id == me
		local rank = after[line.id]
		local start = math.min(from[line.id], fits)
		local box = UI.box(card, 6, head + (i - 1) * row, w - 12, row - 3, if mine then UI.mint else UI.white, 10)
		local badge = UI.box(box, 5, 2, 30, row - 7, UI.faint, 10)
		local number = UI.text(badge, "", 0, 0, 30, row - 7, 19)
		Show.face(box, line.id, 43, 3, row - 9)
		local moved = before[line.id] - rank
		local nameX = 43 + row - 2
		local room = gainX - 12 - nameX - (if moved > 0 then 34 else 0)
		UI.text(box, if mine then T("나") else Show.name(line), nameX, 0, room, row - 3, 18, nil, true)
		if moved > 0 and q.round > 1 then
			UI.text(box, "▲" .. moved, gainX - 44, 0, 32, row - 3, 14, Color3.fromHex("E4572E"))
		end
		local gain = if line.gain > 0 then "+" .. line.gain else "-"
		UI.text(box, gain, gainX - 6, 0, 66, row - 3, 18, if line.gain > 0 then Color3.fromHex("007A63") else UI.muted)
		rows[i] = {
			box = box,
			from = start,
			to = i,
			line = line,
			badge = badge,
			number = number,
			total = UI.text(box, "", totalX - 6, 0, 66, row - 3, 19),
		}
	end
	return function(t: number)
		local glide = if app.settings.reduce then 1 else math.clamp((t - 0.5) / 0.9, 0, 1)
		glide = glide * glide * (3 - 2 * glide)
		for _, item in ipairs(rows) do
			local y = head + (item.from + (item.to - item.from) * glide - 1) * row
			local rank = if glide < 0.5 then before[item.line.id] else after[item.line.id]
			item.number.Text = tostring(rank)
			item.badge.BackgroundColor3 = Show.medals[rank] or UI.faint
			item.box.Position = UDim2.fromOffset(6, y)
			item.total.Text = tostring(math.floor(item.line.total - item.line.gain * (1 - glide) + 0.5))
		end
	end
end

-- What stands on the screen during the show. `foot` is where the bottom row begins. Returns what keeps it moving.
function Show.hud(app: any, q: any, parent: Instance, foot: number, rise: number): (boolean) -> ()
	local layer = UI.box(parent, 0, 0, app.w, app.h, nil)
	layer.Name = "QuizShowHud"
	layer.ZIndex = 4
	local tall = app.h > app.w
	local current = ""
	local tick: ((number) -> ())? = nil
	local first = q.scores[1]
	local won = first ~= nil and first.place ~= nil
	return function(on: boolean)
		local part, t = Show.part(q)
		layer.Visible = on
		if not on or part == current then
			if on and tick then
				tick(t)
			end
			return
		end
		current, tick = part, nil
		layer:ClearAllChildren()
		local top = if tall then 26 else 6 - math.min(rise, 24)
		local size = if tall then 38 else 36
		if part == "reveal" then
			local text = if won then T("정답자 등장!") else T("헉, 다 틀렸다!")
			local label = banner(layer, text, 8, top, app.w - 16, size, if won then UI.gold else UI.white)
			if not app.settings.reduce then
				Effects.pop(label, 0.6)
			end
		elseif part == "stage" then
			banner(layer, T("정답"), 8, top - 4, app.w - 16, if tall then 28 else 22, UI.white)
			local answer = Topics[q.answer]
			local long = (utf8.len(answer) or 0) > 12
			local label = banner(
				layer,
				answer,
				14,
				top + (if tall then 32 else 24),
				app.w - 28,
				if long then 26 else size + 8,
				UI.gold
			)
			if long and tall then
				label.Size = UDim2.fromOffset(app.w - 28, 66)
				UI.wrap(label, 26)
			end
			local own = nil
			for _, line in ipairs(q.scores) do
				if line.id == Players.LocalPlayer.UserId and line.place then
					own = line
				end
			end
			local line = own or first
			-- Clear of the winners: sideways left of the bottom row, upright beside the faces to react with.
			local w, h = if tall then math.min(app.w - 164, 270) else 176, 84
			local card = UI.card(layer, 8, if tall then foot else app.h - h - 10, w, h, UI.paper, 16)
			local score = T("+%d점"):format(line.gain)
			local who = if own then T("%d등!"):format(line.place) else T("1등  ") .. Show.name(line)
			UI.text(card, score, 8, 4, w - 16, 44, 36, Color3.fromHex("E4572E"))
			UI.text(card, who, 8, 49, w - 16, 26, 18)
			if own and q.paid > 0 then
				local coin = UI.box(card, w - 84, -22, 88, 28, UI.gold, 14)
				UI.outline(coin, 2.5)
				UI.text(coin, "+" .. q.paid .. T("코인"), 4, 0, 80, 28, 17)
			end
			if own and not app.settings.reduce then
				Effects.confetti(layer, app.w / 2, app.h * 0.4, 230)
			end
		else
			tick = ranking(app, q, layer, foot, rise)
			if tick then
				tick(t)
			end
		end
	end
end

return Show
