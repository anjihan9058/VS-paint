--!strict
-- The quiz everybody in the plaza plays together. It runs only while somebody stands on the quiz floor.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(shared.Config)
local Place = require(shared.QuizPlaza)
local Net = require(script.Parent.Network)
local Profile = require(script.Parent.ProfileService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Rules = require(script.Parent.QuizRules)
local Pool = require(script.Parent.QuizPool)

local Board = {}
local Q, P = Config.Quiz, Config.QuizPlaza
local rng = Random.new()
local recent: { number } = {}
local current: any = nil
local steady: { [number]: { pad: number, since: number } } = {}
local moved: { [Player]: number } = {}
local told: { [Player]: string } = {}
local pictured: { [Player]: string } = {}
-- Walking takes a moment to reach the server, so feet are read slightly after the bell.
local grace = 0.3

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

local function view(show: any, p: Player): any
	local hidden = covered(show, p)
	local packet: any = {
		phase = if show.pulled then "pulled" else show.phase,
		token = show.token,
		choices = show.choices,
		deadline = show.deadline,
		duration = show.duration,
		source = show.source,
		mode = show.mode,
		mine = show.row ~= nil and table.find(show.row.owners, p.UserId) ~= nil,
		hidden = hidden,
		today = Rules.today(Profile.get(p.UserId), Rules.day(os.time())),
	}
	if show.phase == "result" and not show.pulled then
		local own = show.results[p.UserId]
		packet.answer = show.answer
		packet.picked = if own then own.picked else 0
		packet.paid = if own then own.paid else 0
		packet.players = show.players
		packet.right = show.right
	end
	if not hidden and pictured[p] ~= show.token then
		pictured[p] = show.token
		packet.pixels = show.pixels
	end
	return packet
end

-- Tells each nearby player what is on the board, once per change. The picture itself travels once per question.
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
	for p in pairs(near) do
		local key = "idle"
		if show then
			key = show.token .. show.phase .. (if show.pulled then "-" elseif show.hurried then "+" else "")
		end
		if told[p] ~= key then
			told[p] = key
			Net.send(p, "QuizBoard", if show then view(show, p) else { phase = "idle" })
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

local function judge(show: any)
	local day = Rules.day(os.time())
	for p, spot in pairs(crowd(Place.radius)) do
		local id = p.UserId
		local pad = Place.pad(spot.X, spot.Z)
		local author = show.row ~= nil and table.find(show.row.owners, id) ~= nil
		local own = { picked = pad, paid = 0 }
		show.results[id] = own
		if pad > 0 and not author and not covered(show, p) then
			show.players += 1
			if pad == show.answer then
				show.right += 1
				own.paid = math.clamp(Q.Daily - Rules.today(Profile.get(id), day), 0, Q.Coins)
				if own.paid > 0 then
					task.spawn(pay, p, "plaza/" .. show.token, day)
				end
			end
		end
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

-- Nobody has to sit out the clock once every guesser has settled on a pad.
local function hurry(show: any)
	local stamp = clock()
	local everyone, guests = true, 0
	for p, spot in pairs(crowd(Place.radius)) do
		local id = p.UserId
		if (show.row and table.find(show.row.owners, id)) or covered(show, p) then
			continue
		end
		guests += 1
		local pad = Place.pad(spot.X, spot.Z)
		local seen = steady[id]
		if not seen or seen.pad ~= pad then
			-- Still on the pad of the last question: leave time to look at the picture first.
			seen = { pad = pad, since = if seen then stamp else stamp + P.Look }
			steady[id] = seen
		end
		everyone = everyone and pad > 0 and stamp - seen.since >= P.Settled
	end
	if everyone and guests > 0 and show.deadline - stamp > P.Hurry then
		show.deadline = stamp + P.Hurry
		show.hurried = true
	end
end

-- Waits for the bell. False when everybody left or the drawing was reported.
local function hold(show: any, seconds: number): boolean
	while clock() < show.deadline + seconds do
		if show.phase == "question" and not show.hurried then
			hurry(show)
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
		sync()
		task.wait(0.5)
		return
	end
	local art = Pool.shared(viewers, roll, recent) or Pool.bot(Rules.plaza(recent, roll), rng)
	table.insert(recent, art.topic)
	if #recent > Q.Count * 2 then
		table.remove(recent, 1)
	end
	local q = Rules.board(art.topic, clock(), roll)
	local show: any = {
		phase = "question",
		token = HttpService:GenerateGUID(false),
		choices = q.choices,
		answer = q.answer,
		duration = q.duration,
		deadline = q.deadline,
		source = art.source,
		mode = art.mode,
		pixels = art.pixels,
		row = art.row,
		profiles = art.profiles,
		players = 0,
		right = 0,
		results = {},
		votes = {},
		pulled = false,
		hurried = false,
	}
	table.clear(steady)
	current = show
	if hold(show, grace) then
		judge(show)
		show.phase = "result"
		show.duration = P.Result
		show.deadline = clock() + P.Result
		hold(show, 0)
		task.spawn(settle, show)
	end
	if show.pulled then
		sync()
		task.wait(2.5)
	end
end

-- The shortcut from the lobby. A few steps apart, so people do not land inside each other.
local function visit(p: Player)
	local body = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if
		not body
		or not body:IsA("BasePart")
		or not Play.inLobby(p)
		or not Accounts.canPlay(p)
		or (moved[p] and clock() - moved[p] < 2)
	then
		return
	end
	moved[p] = clock()
	local x, z = Place.out(Place.door.x + rng:NextInteger(-6, 6), Place.door.z)
	local fx, fz = Place.out(0, Place.board.z)
	p.Character:PivotTo(CFrame.lookAt(Vector3.new(x, 4, z), Vector3.new(fx, 4, fz)))
end

local function act(p: Player, action: any, key: any)
	if action == "visit" then
		visit(p)
		return
	end
	local show = current
	if not show or not show.row or show.pulled or key ~= show.token or pictured[p] ~= show.token then
		return
	end
	local id = p.UserId
	if table.find(show.row.owners, id) or covered(show, p) then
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
