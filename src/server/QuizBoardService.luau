--!strict
-- The quiz everybody in the plaza plays together: one drawing on the board, everybody types, the first right answer wins.
-- It runs only while somebody is on the quiz floor. Guesses are judged here and never stored or shown to anybody else.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(shared.Config)
local Place = require(shared.QuizPlaza)
local Theme = require(shared.TopicRules)
local Net = require(script.Parent.Network)
local Profile = require(script.Parent.ProfileService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Rules = require(script.Parent.QuizRules)
local Pool = require(script.Parent.QuizPool)
local Answer = require(script.Parent.QuizAnswer)
local Plaza = require(script.Parent.PlazaQuiz)

local Board = {}
local Q, P = Config.Quiz, Config.QuizPlaza
local rng = Random.new()
local recent: { number } = {}
local current: any = nil
local moved: { [Player]: number } = {}
local told: { [Player]: string } = {}
local pictured: { [Player]: string } = {}
local posts: { number } = {}
-- Points of everybody who is still here, and the number of questions since somebody came.
local totals: { [number]: number } = {}
local round = 0
local felt: { [Player]: number } = {}
-- An answer sent on the last tick still counts.
local grace = 0.4

local function roll(n: number): number
	return rng:NextInteger(1, n)
end
local function clock(): number
	return workspace:GetServerTimeNow()
end

-- Everybody free to play within `reach` of the middle, with where they stand.
local function crowd(reach: number): { [Player]: Vector3 }
	local found = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local body = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and Accounts.canPlay(p) and Play.inLobby(p) then
			local spot = body.Position
			if Place.distance(spot.X, spot.Z) <= reach then
				found[p] = spot
			end
		end
	end
	return found
end

local function covered(show: any, p: Player): boolean
	if show.pulled then
		return true
	end
	if not show.row or table.find(show.row.owners, p.UserId) then
		return false
	end
	-- Someone who walks up later may have a block with an artist.
	local mine = Profile.get(p.UserId)
	for _, id in ipairs(show.row.owners) do
		if not mine or mine.blocked[tostring(id)] or show.profiles[id].blocked[tostring(p.UserId)] then
			return true
		end
	end
	return false
end

-- One line per guesser: the right ones in the order they got there, then by how close the best guess came.
-- An artist who only watches is left out, so nobody can tell who drew it.
local function scores(show: any): { any }
	local list = {}
	for id, entry in pairs(show.entries) do
		table.insert(list, { id = id, name = entry.name, near = entry.near, place = entry.place })
		if show.phase == "result" then
			list[#list].gain, list[#list].total = entry.gain or 0, totals[id] or 0
		end
	end
	table.sort(list, function(a, b)
		if a.place or b.place then
			return (a.place or 99) < (b.place or 99)
		end
		if a.near ~= b.near then
			return (a.near or -1) > (b.near or -1)
		end
		return a.id > b.id
	end)
	return list
end

local function view(show: any, p: Player): any
	local hidden = covered(show, p)
	local own = show.entries[p.UserId]
	local packet: any = {
		phase = if show.pulled then "pulled" else show.phase,
		token = show.token,
		length = Answer.length(Rules.title(p, show.topic)),
		hint = Answer.hint(Rules.title(p, show.topic), show.stage),
		stage = show.stage,
		deadline = show.deadline,
		duration = show.duration,
		source = show.source,
		mode = show.mode,
		mine = show.row ~= nil and table.find(show.row.owners, p.UserId) ~= nil,
		hidden = hidden,
		round = show.round,
		right = show.right,
		today = Rules.today(Profile.get(p.UserId), Rules.day(os.time())),
		scores = show.scores,
		near = if own then own.near else nil,
		place = if own then own.place else nil,
	}
	if show.phase == "result" and not show.pulled then
		packet.answer = show.topic
		packet.paid = if show.first == p then show.paid else 0
	end
	if not hidden and pictured[p] ~= show.token then
		pictured[p] = show.token
		packet.pixels = show.pixels
	end
	return packet
end

-- Tells each nearby player what is on the board, once per change. The picture itself travels once per question,
-- and scores, clues and a shorter clock go out as small updates.
local function sync()
	local show = current
	local near = crowd(Place.near)
	for p in pairs(told) do
		if not near[p] then
			told[p] = nil
			pictured[p] = nil
			Net.send(p, "QuizBoard", { phase = "idle" })
		end
	end
	local fresh = show ~= nil and show.changed and show.phase == "question"
	if show then
		if show.changed then
			show.scores = scores(show)
		end
		show.changed = false
	end
	for p in pairs(near) do
		local key = if show
			then show.token .. show.phase .. Rules.language(p) .. (if show.pulled then "-" else "")
			else "idle"
		if told[p] ~= key then
			told[p] = key
			Net.send(p, "QuizBoard", if show then view(show, p) else { phase = "idle" })
		elseif show and fresh then
			Net.send(p, "QuizBoard", {
				phase = "update",
				token = show.token,
				hint = Answer.hint(Rules.title(p, show.topic), show.stage),
				stage = show.stage,
				deadline = show.deadline,
				scores = show.scores,
			})
		end
	end
end

local function pay(p: Player, key: string, day: number)
	local ok = Profile.update(p.UserId, function(profile)
		return Rules.award(profile, key, day)
	end)
	if ok then
		Accounts.send(p)
	else
		Net.notice(p, "코인을 저장하지 못했어요. 다음 문제에서 다시 도전해 주세요.")
	end
end

local function guest(show: any, p: Player): boolean
	return not (show.row and table.find(show.row.owners, p.UserId)) and not covered(show, p)
end

-- Seats the bots that make up for missing people, at desks nobody uses.
local function fill(show: any)
	local people, used = 0, {}
	for p, spot in pairs(crowd(Place.radius)) do
		used[Place.desk(spot.X, spot.Z)] = true
		if guest(show, p) then
			people += 1
		end
	end
	local want = math.clamp(P.Fill - people, 0, #Plaza.names)
	local places = {}
	for i = 1, #Plaza.names do
		places[i] = 0
	end
	local function free(desk: number): boolean
		return desk > 0 and not used[desk] and not Plaza.taken(desk) and not table.find(places, desk)
	end
	for i = 1, want do
		-- A bot keeps its desk from question to question while nobody wants it.
		if free(posts[i] or 0) then
			places[i] = posts[i]
		else
			for desk = 1, #Place.desks do
				if free(desk) then
					places[i] = desk
					break
				end
			end
		end
		if places[i] > 0 then
			show.entries[-i] = { name = Plaza.names[i] }
			-- Now and then somebody has no idea and writes nothing.
			show.bots[i] = if roll(9) == 9 then {} else Rules.warm(show.duration, roll)
		end
	end
	posts = places
	Plaza.arrange(places)
end

-- Newcomers get a line, clues open up, and bots make their guesses.
local function tick(show: any)
	local passed = show.duration - (show.bell - clock())
	for p in pairs(crowd(Place.radius)) do
		if not show.entries[p.UserId] and guest(show, p) then
			show.entries[p.UserId] = { name = p.DisplayName, player = p }
			show.changed = true
		end
	end
	local stage = if passed >= show.duration * 0.7 then 2 elseif passed >= show.duration * 0.38 then 1 else 0
	if stage > show.stage then
		show.stage = stage
		show.changed = true
	end
	for i, steps in pairs(show.bots) do
		local step = steps[1]
		if step and passed >= step.at then
			table.remove(steps, 1)
			show.entries[-i].near = step.near
			show.changed = true
		end
	end
	-- Never before a person: the coins and the first place are theirs.
	local late = show.late
	if late and clock() >= late.at then
		show.late = nil
		show.right += 1
		local entry = show.entries[late.id]
		entry.near, entry.place = 100, show.right
		show.changed = true
	end
end

-- Whoever fills a seat may get it as well, a moment after the first person did.
local function follow(show: any, room: number)
	local best = nil
	for i in pairs(show.bots) do
		local entry = show.entries[-i]
		if not best or (entry.near or 0) > (show.entries[best].near or 0) then
			best = -i
		end
	end
	if best and roll(100) <= P.Follow then
		show.late = { id = best, at = clock() + room * (0.3 + roll(50) / 100) }
	end
end

local function guess(show: any, p: Player, value: any)
	local id = p.UserId
	local own = show.entries[id]
	local stamp = clock()
	if
		show.phase ~= "question"
		or stamp > show.deadline + grace
		or not own
		or own.place
		or (own.at and stamp - own.at < P.Gap)
		or (own.tries or 0) >= P.Tries
		or not Answer.valid(value)
		or Answer.length(value) == 0
	then
		return
	end
	own.at = stamp
	own.tries = (own.tries or 0) + 1
	local near = Answer.near(Rules.title(p, show.topic), value)
	-- Whole sentences are long to type on a phone, so there a nearly right one is right.
	if Theme.isStory(show.topic) and near >= P.StoryNear then
		near = 100
	end
	own.near = math.max(own.near or 0, near)
	if near == 100 then
		show.right += 1
		own.place = show.right
		local opened = show.first == nil
		show.first = show.first or p
		-- The rest get a last chance to finish what they are typing. With nobody left to wait for, the answer comes up.
		local waiting = false
		for other in pairs(crowd(Place.radius)) do
			local entry = show.entries[other.UserId]
			waiting = waiting or (entry ~= nil and not entry.place)
		end
		show.deadline = math.min(show.deadline, stamp + (if waiting then P.Hurry else 2))
		if opened then
			follow(show, show.deadline - stamp)
		end
	end
	show.changed = true
	Net.send(p, "QuizBoard", {
		phase = "guess",
		token = show.token,
		near = near,
		best = own.near,
		place = own.place,
	})
end

-- Points for the ranking between questions. They are worth nothing else and are gone when somebody leaves.
local function count(show: any)
	for id, entry in pairs(show.entries) do
		entry.gain = if entry.place
			then P.Points[entry.place] or P.Later
			elseif (entry.near or 0) >= P.CloseNear then P.Close
			else 0
		totals[id] = (totals[id] or 0) + entry.gain
	end
end

local function judge(show: any)
	local winner = show.first
	if not winner then
		return
	end
	local day = Rules.day(os.time())
	show.paid = math.clamp(Q.Daily - Rules.today(Profile.get(winner.UserId), day), 0, P.First)
	if show.paid > 0 and winner.Parent == Players then
		task.spawn(pay, winner, "plaza/" .. show.token, day)
	end
end

-- Artists are paid for recommendations once per showing, wherever they are. A reported drawing earns nothing.
local function settle(show: any)
	if not show.row or show.pulled or not next(show.votes) then
		return
	end
	local day = Rules.day(os.time())
	local voters = {}
	for id in pairs(show.votes) do
		local ok = Profile.update(id, function(profile)
			return Rules.like(profile, show.row.id)
		end)
		if ok then
			table.insert(voters, id)
		end
	end
	if #voters == 0 then
		return
	end
	Pool.like(show.row, #voters)
	for _, id in ipairs(show.row.owners) do
		local gain = 0
		local ok = Profile.update(id, function(profile)
			local before = profile.coins
			local result = Rules.royalty(profile, show.token, voters, day)
			gain = profile.coins - before
			return result
		end)
		local artist = Players:GetPlayerByUserId(id)
		if ok and artist then
			Accounts.send(artist)
			if gain > 0 and Play.inLobby(artist) then
				Net.notice(
					artist,
					"퀴즈 광장에서 내 그림이 추천 "
						.. #voters
						.. "개를 받았어요!  +"
						.. gain
						.. "코인"
				)
			end
		end
	end
end

-- Waits for the bell. False when everybody left or the drawing was reported.
local function hold(show: any, seconds: number): boolean
	while clock() < show.deadline + seconds do
		if show.phase == "question" then
			tick(show)
		end
		sync()
		if show.pulled or not next(crowd(Place.radius)) then
			return false
		end
		task.wait(0.2)
	end
	return true
end

local function cycle()
	local viewers = {}
	for p in pairs(crowd(Place.radius)) do
		viewers[p.UserId] = Profile.get(p.UserId)
	end
	if not next(viewers) then
		current = nil
		table.clear(totals)
		round = 0
		sync()
		task.wait(0.5)
		return
	end
	local art = Pool.shared(viewers, roll, recent) or Pool.bot(Rules.plaza(recent, roll), rng)
	table.insert(recent, art.topic)
	if #recent > Q.Count * 2 then
		table.remove(recent, 1)
	end
	round += 1
	local topic = art.topic
	local duration = math.max(P.Seconds, Rules.seconds(topic))
	local bell = clock() + duration
	local show: any = {
		phase = "question",
		token = HttpService:GenerateGUID(false),
		topic = topic,
		round = round,
		stage = 0,
		duration = duration,
		-- `deadline` moves closer once somebody is right. Clues and bots go by the first plan.
		bell = bell,
		deadline = bell,
		source = art.source,
		mode = art.mode,
		pixels = art.pixels,
		row = art.row,
		profiles = art.profiles,
		entries = {},
		bots = {},
		scores = {},
		right = 0,
		paid = 0,
		votes = {},
		pulled = false,
		changed = true,
	}
	fill(show)
	current = show
	if hold(show, grace) then
		judge(show)
		count(show)
		show.phase = "result"
		show.changed = true
		show.duration = if show.right > 0 then P.Result else P.Missed
		show.deadline = clock() + show.duration
		hold(show, 0)
		task.spawn(settle, show)
	end
	if show.pulled then
		sync()
		task.wait(2.5)
	end
end

-- The shortcut from the lobby: straight to a free desk, or just inside when all are taken.
local function visit(p: Player)
	local body = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	local human = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if
		not body
		or not body:IsA("BasePart")
		or not human
		or human.Sit
		or not Play.inLobby(p)
		or not Accounts.canPlay(p)
		or (moved[p] and clock() - moved[p] < 2)
	then
		return
	end
	moved[p] = clock()
	local used = {}
	for _, spot in pairs(crowd(Place.radius)) do
		used[Place.desk(spot.X, spot.Z)] = true
	end
	for i = 1, #Place.desks do
		if not used[i] and not Plaza.taken(i) and not table.find(posts, i) then
			Plaza.sit(i, human)
			return
		end
	end
	local x, z = Place.out(Place.door.x + rng:NextInteger(-6, 6), Place.door.z)
	local fx, fz = Place.out(0, Place.board.z)
	p.Character:PivotTo(CFrame.lookAt(Vector3.new(x, 4, z), Vector3.new(fx, 4, fz)))
end

-- One of three faces for everybody nearby to see. Only its number travels.
local function react(p: Player, face: any)
	local entry = current and current.entries[p.UserId]
	if
		type(face) ~= "number"
		or face % 1 ~= 0
		or face < 1
		or face > Place.faces
		or not entry
		or not crowd(Place.radius)[p]
	then
		return
	end
	if felt[p] and clock() - felt[p] < P.React then
		return
	end
	felt[p] = clock()
	for other in pairs(told) do
		local mine = Profile.get(other.UserId)
		if mine and not mine.blocked[tostring(p.UserId)] then
			Net.send(other, "QuizBoard", { phase = "react", id = p.UserId, name = entry.name, face = face })
		end
	end
end

local function act(p: Player, action: any, key: any, value: any)
	if action == "visit" then
		visit(p)
		return
	elseif action == "react" then
		react(p, key)
		return
	end
	local show = current
	if not show or show.pulled or key ~= show.token or pictured[p] ~= show.token then
		return
	end
	if action == "guess" then
		guess(show, p, value)
		return
	end
	if not show.row then
		return
	end
	local id = p.UserId
	if not guest(show, p) then
		return
	end
	if action == "like" and show.phase == "result" and not show.votes[id] then
		local profile = Profile.get(id)
		if profile and profile.quizLikes and table.find(profile.quizLikes, show.row.id) then
			Net.notice(p, "이미 추천한 그림이에요.")
			return
		end
		show.votes[id] = true
		Net.notice(p, "추천 완료! 그린 사람에게 코인이 가요.")
	elseif action == "report" then
		-- Off the board for everybody at once. The entry waits for another review, as in the private quiz.
		show.pulled = true
		local ok = Pool.flag(show.row)
		Net.notice(
			p,
			if ok
				then "그림을 숨기고 재검토로 보냈어요."
				else "그림을 숨겼어요. 재검토 요청은 확인이 필요해요."
		)
	end
end

function Board.start()
	Net.listen("QuizPlaza", act)
	Players.PlayerRemoving:Connect(function(p)
		told[p] = nil
		pictured[p] = nil
		moved[p] = nil
		felt[p] = nil
		totals[p.UserId] = nil
	end)
	task.spawn(function()
		while true do
			local ok, reason = pcall(cycle)
			if not ok then
				warn("[HalfDraw] Quiz plaza", reason)
				current = nil
				task.wait(5)
			end
		end
	end)
end

return Board
