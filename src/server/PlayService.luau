--!strict
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(Shared.Config)
local Math = require(Shared.CanvasMath)
local Challenge = require(Shared.Challenge)
local Codec = require(Shared.ArtworkCodec)
local Topics = require(Shared.Topics)
local Queue = require(script.Parent.QueueService)
local Match = require(script.Parent.MatchService)
local Canvas = require(script.Parent.CanvasService)
local Artist = require(Shared.BotArtist)
local Honor = require(script.Parent.HonorRules)
local Net = require(script.Parent.Network)
-- Profile and commerce adapters are attached at startup. Match timing never waits on persistent I/O.
local hooks: any = nil
local Plaza = require(script.Parent.Plaza)
local log = require(script.Parent.Analytics)

local Play = {}
local queue = Queue.new()
local matches: { [string]: any } = {}
local byId: { [number]: any } = {}
local joining: { [Player]: number } = {}
local previousChallenge: { [number]: number } = {}
local recent: { [number]: { number } } = {}
local tokens = 0
local rng = Random.new()
local RoundLock = require(script.Parent.RoundLock)
local function now(): number
	return workspace:GetServerTimeNow()
end

local function get(id: number): Player?
	return Players:GetPlayerByUserId(id)
end

local function lock(player: Player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		RoundLock.acquire(player.UserId, root)
	end
end

local function forEach(m: any, callback: (Player, number) -> ())
	for _, id in ipairs(m.participants) do
		local p = get(id)
		if p and not m.left[id] and byId[id] == m then
			callback(p, id)
		end
	end
end

local function counts()
	local two, four = #queue.lines[2], #queue.lines[4]
	Plaza.setCounts(two, four)
	for _, player in ipairs(Players:GetPlayers()) do
		Net.send(player, "Queues", two, four)
	end
end

local function state(m: any)
	forEach(m, function(player, id)
		Net.send(player, "MatchState", Match.view(m, id))
	end)
end

local function lobby(player: Player, mode: number?, cancelled: boolean?)
	Net.send(player, "MatchState", { state = "Lobby", mode = mode, cancelled = cancelled == true })
end

local function close(m: any, cancelled: boolean)
	m.state = "Closed"
	forEach(m, function(p, id)
		byId[id] = nil
		RoundLock.release(id)
		lobby(p, m.mode, cancelled)
	end)
	matches[m.id] = nil
	if m.votes and next(m.votes) then
		task.spawn(hooks.honor, m, Play.inLobby)
	end
end

local function roll(n: number): number
	return rng:NextInteger(1, n)
end

-- Seats without a person go to bots. `practice` marks a round that was asked for without waiting.
local function start(ids: { number }, mode: number, practice: boolean?)
	local stamp = now()
	local key = HttpService:GenerateGUID(false)
	local topic = Match.topic(ids, recent, #Topics, roll)
	local m = if #ids < mode
		then Match.withBots(ids, mode, key, topic, stamp, roll)
		else Match.new(ids, key, topic, stamp, roll)
	m.practice = practice == true
	Match.rotateChallenge(m, previousChallenge)
	matches[m.id] = m
	for _, id in ipairs(ids) do
		local player = assert(get(id))
		byId[id] = m
		m.boards[id] = Canvas.new(m.mode, hooks.rights(player), stamp)
		lock(player)
		if not m.bots then
			log(player, "match_start")
		end
	end
	state(m)
	for _, id in ipairs(ids) do
		local player = get(id)
		if player then
			task.spawn(hooks.began, player)
		end
	end
end

local function tryMatch(mode: number)
	while #queue.lines[mode] >= mode do
		local ids = Queue.take(queue, mode, hooks.compatible)
		if not ids then
			break
		end
		start(ids, mode)
	end
	counts()
end

-- Nobody waits longer than their own limit. People in line play together and bots fill what is left.
local function fillDue(stamp: number)
	for _, mode in ipairs({ 2, 4 }) do
		local ids = Queue.takeDue(queue, mode, stamp, hooks.compatible)
		if ids then
			start(ids, mode)
			counts()
		end
	end
end

local function join(player: Player, mode: any)
	if mode ~= 2 and mode ~= 4 then
		return
	end
	local id = player.UserId
	if byId[id] or joining[player] or queue.byId[id] then
		return
	end
	if not hooks.canPlay(player) then
		Net.notice(player, "매칭 준비 중이에요. 프로필과 공개 설정을 확인해 주세요.")
		return
	end
	tokens += 1
	local token = tokens
	joining[player] = token
	local since, first = now(), hooks.first(player)
	local due = since + (if first then Config.FirstWait else Config.FillWait)
	Net.send(player, "MatchState", { state = "Queued", mode = mode, since = since, due = due, first = first })
	hooks.refresh(player)
	if joining[player] ~= token or player.Parent ~= Players then
		return
	end
	joining[player] = nil
	if Queue.join(queue, id, mode, now(), due) then
		log(player, "queue_join")
		hooks.profile(player)
		tryMatch(mode)
	end
end

-- One player, no waiting. Bots sketch the remaining regions when the round is revealed.
local function botJoin(player: Player, mode: any)
	if mode ~= 2 and mode ~= 4 then
		return
	end
	local id = player.UserId
	if byId[id] or joining[player] then
		return
	end
	if not hooks.canPlay(player) then
		Net.notice(player, "아직 시작할 수 없어요. 프로필과 공개 설정을 확인해 주세요.")
		return
	end
	if Queue.leave(queue, id) then
		counts()
	end
	tokens += 1
	local token = tokens
	joining[player] = token
	hooks.refresh(player)
	if joining[player] ~= token or player.Parent ~= Players then
		return
	end
	joining[player] = nil
	start({ id }, mode, true)
end

local function leaveQueue(player: Player)
	local pending = joining[player]
	joining[player] = nil
	if Queue.leave(queue, player.UserId) or pending then
		lobby(player)
		counts()
	end
end

function Play.current(player: Player, key: any): any
	local m = byId[player.UserId]
	if m and key == m.id and not m.left[player.UserId] then
		return m
	end
	return nil
end

function Play.inLobby(player: Player): boolean
	return not byId[player.UserId] and not queue.byId[player.UserId] and not joining[player]
end

local function leaveMatch(player: Player, m: any, replay: boolean)
	local id = player.UserId
	local wasReveal = m.state == "Reveal"
	Match.leave(m, id)
	byId[id] = nil
	RoundLock.release(id)
	if m.state == "Closed" then
		close(m, not wasReveal)
	elseif not wasReveal then
		local remaining, ready = Match.count(m)
		if m.state == "Drawing" and remaining == ready then
			m.deadline = now()
		end
		state(m)
	end
	-- A replay can fail eligibility or wait on a rights lookup. Always end the old view first.
	lobby(player)
	if replay and wasReveal then
		log(player, "replay")
		if m.practice then
			botJoin(player, m.mode)
		else
			join(player, m.mode)
		end
	end
end

local function reveal(m: any)
	local pieces, participants, labels = {}, {}, {}
	for slot, id in ipairs(m.participants) do
		local p = get(id)
		if p and not m.left[id] then
			pieces[slot] = m.boards[id].board.pixels
			participants[slot] = id
			labels[slot] = p.DisplayName
		else
			participants[slot] = 0
			labels[slot] = "빈 자리"
		end
	end
	if m.bots or m.filled then
		local bot = 0
		for slot, id in ipairs(m.participants) do
			if id == 0 then
				bot += 1
				labels[slot] = Artist.names[bot]
				pieces[slot] = Artist.draw(m.topicId, m.mode, slot, function()
					return rng:NextNumber()
				end)
			end
		end
	end
	local achieved, team = {}, not m.missing and not m.bots and not m.filled
	m.eligible = table.create(m.mode, false)
	for slot, id in ipairs(participants) do
		if id ~= 0 then
			m.eligible[slot] = Canvas.eligible(m.boards[id])
			achieved[id] = m.eligible[slot]
				and Challenge.progress(m.challenge, pieces[slot], slot) >= Challenge.goals[m.challenge].target
			team = team and achieved[id]
		end
	end
	local pixels = Math.compose(m.mode, pieces)
	m.art = {
		id = m.id,
		topicId = m.topicId,
		mode = m.mode,
		participants = participants,
		created = os.time(),
		pixels = Codec.encode(pixels),
		review = "private",
		bots = if m.bots then true else nil,
		filled = m.filled,
	}
	m.totals = { 0, 0, 0 }
	m.votes = {}
	-- A single complete buffer is sent to this match only. No per-region partial reveals.
	forEach(m, function(player, id)
		Net.send(player, "RevealResult", {
			state = "Reveal",
			challenge = m.challenge,
			achieved = achieved[id],
			team = team,
			eligible = m.eligible,
			id = m.id,
			mode = m.mode,
			deadline = m.deadline,
			topicId = m.topicId,
			pixels = pixels,
			participants = participants,
			labels = labels,
			bots = m.bots == true,
			filled = m.filled,
		})
		if m.bots then
			return
		end
		log(player, "match_complete")
		if m.eligible[m.regions[id]] then
			task.defer(hooks.reward, player, m.id, m.mode, achieved[id])
		end
	end)
end

local function step()
	local stamp = now()
	fillDue(stamp)
	for _, m in pairs(matches) do
		if Match.advance(m, stamp) then
			if m.state == "Closed" then
				close(m, false)
			elseif m.state == "Reveal" then
				reveal(m)
			else
				state(m)
			end
		end
	end
end

function Play.track(player: Player)
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and player.Character == character and byId[player.UserId] then
			lock(player)
		end
	end)
end

function Play.remove(player: Player)
	leaveQueue(player)
	local m = byId[player.UserId]
	if m then
		leaveMatch(player, m, false)
	end
	RoundLock.release(player.UserId)
	previousChallenge[player.UserId] = nil
	recent[player.UserId] = nil
end

function Play.start(adapters: any)
	hooks = adapters
	Plaza.build(join, function(player, menu, item)
		if Play.inLobby(player) then
			Net.send(player, "Menu", menu, item)
		end
	end, botJoin)
	Net.listen("Hello", function(player)
		hooks.profile(player)
		Net.send(player, "Queues", #queue.lines[2], #queue.lines[4])
	end)
	Net.listen("QueueJoin", join)
	Net.listen("QueueLeave", leaveQueue)
	Net.listen("BotJoin", botJoin)
	Net.listen("ExitMatch", function(player, key, replay)
		local m = Play.current(player, key)
		if m then
			leaveMatch(player, m, replay == true)
		end
	end)
	Net.listen("StrokeBatch", function(player, key, seq, batch)
		local m = Play.current(player, key)
		local id, stamp = player.UserId, now()
		if not m or not Match.canDraw(m, id, stamp) then
			return
		end
		local slot = m.boards[id]
		local reason = Canvas.receive(slot, stamp, m.deadline, seq, batch)
		Net.send(player, "StrokeAck", m.id, slot.seq, reason)
	end)
	Net.listen("SetReady", function(player, key, on, after)
		local m = Play.current(player, key)
		local id = player.UserId
		if not m or not Match.canDraw(m, id, now()) then
			return
		end
		Canvas.setReady(m.boards[id], on, after)
		local n, ready = Match.count(m)
		if (m.missing or m.bots) and n == ready then
			m.deadline = now()
		end
		state(m)
	end)
	Net.listen("React", function(player, key, index)
		local m = Play.current(player, key)
		local id = player.UserId
		if not m or m.state ~= "Reveal" or now() >= m.deadline or m.hidden[id] then
			return
		end
		if type(index) ~= "number" or not Config.Reactions[index] then
			return
		end
		m.reactions[id] = m.reactions[id] or {}
		if m.reactions[id][index] then
			return
		end
		m.reactions[id][index] = true
		m.totals[index] += 1
		forEach(m, function(other, otherId)
			Net.send(other, "Reactions", m.id, m.totals, m.reactions[otherId] or {})
		end)
	end)
	Net.listen("Recommend", function(player, key, slot)
		local m = Play.current(player, key)
		local id = player.UserId
		if not m or m.hidden[id] or now() >= m.deadline or not Honor.vote(m, id, slot) then
			return
		end
		log(player, "recommend")
		local totals = Honor.count(m)
		forEach(m, function(other, otherId)
			Net.send(other, "Votes", m.id, totals, m.votes[otherId])
		end)
	end)
	RunService.Heartbeat:Connect(step)
end

return Play
