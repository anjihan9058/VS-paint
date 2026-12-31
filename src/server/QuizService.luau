--!strict
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Artist = require(shared.BotArtist)
local Math = require(shared.CanvasMath)
local Q = require(shared.Config).Quiz
local Admin = require(script.Parent.AdminAccess)
local Net = require(script.Parent.Network)
local Profile = require(script.Parent.ProfileService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Rules = require(script.Parent.QuizRules)
local Answer = require(script.Parent.QuizAnswer)
local Topics = require(shared.Topics)
local Pool = require(script.Parent.QuizPool)

local Quiz = {}
local sessions: { [Player]: any } = {}
local lastShare: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}
local recent: { [Player]: { number } } = {}
local reviews: { [Player]: any } = {}
local starts: { [Player]: number } = {}
local rng = Random.new()

local function roll(n: number): number
	return rng:NextInteger(1, n)
end
local function token(): string
	return HttpService:GenerateGUID(false)
end
local function clock(): number
	return workspace:GetServerTimeNow()
end
local function ready(p: Player): boolean
	return p.Parent == Players and Accounts.canPlay(p) and Play.inLobby(p)
end
local function send(p: Player, packet: any)
	Net.send(p, "QuizState", packet)
end
local function problem(p: Player, message: string)
	send(p, { phase = "error", message = message })
end

local function picture(round: any): any
	local topic = Rules.bot(round, roll)
	local function nextNumber(): number
		return rng:NextNumber()
	end
	local pieces = { Artist.quizTile(topic, 1, nextNumber), Artist.quizTile(topic, 2, nextNumber) }
	return { pixels = Math.compose(2, pieces), topic = topic, mode = 2, source = "bot" }
end

local function ask(p: Player, gameplay: any)
	local art = Pool.next(p, gameplay)
	if not ready(p) or sessions[p] ~= gameplay then
		return
	end
	art = art or picture(gameplay)
	Rules.ask(gameplay, art.topic, art.source, token(), clock())
	recent[p] = gameplay.recent
	gameplay.row = art.row
	local packet: any = Rules.view(gameplay)
	local profile = Profile.get(p.UserId)
	packet.today = Rules.today(profile, Rules.day(os.time()))
	packet.pixels = art.pixels
	packet.mode = art.mode
	send(p, packet)
	local current = gameplay.current
	for stage, fraction in ipairs({ 0.38, 0.7 }) do
		task.delay(current.duration * fraction, function()
			if
				sessions[p] == gameplay
				and gameplay.current == current
				and not current.picked
				and ready(p)
				and clock() < current.deadline
			then
				send(p, {
					phase = "hint",
					token = current.token,
					hint = Answer.hint(Topics[current.topic], stage),
					stage = stage,
				})
			end
		end)
	end
end

local function finish(p: Player, round: any)
	local packet: any = Rules.view(round)
	local currentProfile = Profile.get(p.UserId)
	packet.today = Rules.today(currentProfile, Rules.day(os.time()))
	if round.index == Q.Count then
		round.day = round.day or Rules.day(os.time())
		local profile = Profile.get(p.UserId)
		if not profile then
			return
		end
		if round.score > 0 and not round.paid and Rules.today(profile, round.day) < Q.Daily then
			local ok, _, saved = Profile.update(p.UserId, function(current)
				return Rules.pay(current, round, round.day)
			end)
			if not ok then
				packet.retry = true
				send(p, packet)
				return
			end
			profile = saved
			Accounts.send(p)
		end
		local record = profile.quiz
		round.paid = if record and record.day == round.day then record.receipts[round.id] or 0 else 0
		packet.paid = round.paid
		packet.today = Rules.today(profile, round.day)
	end
	send(p, packet)
end

local function payArtists(row: any)
	if not row then
		return
	end
	for _, id in ipairs(row.owners) do
		task.defer(function()
			if not Pool.credit(id, row) then
				return
			end
			local author = Players:GetPlayerByUserId(id)
			if author then
				Accounts.send(author)
				Net.notice(
					author,
					"내 그림이 퀴즈에 채택됐어요!  +" .. Q.ArtistCoins .. "코인",
					"quizConsent"
				)
			end
		end)
	end
end

local function manage(p: Player, action: string, key: any, value: any)
	if action == "share" then
		if type(key) ~= "string" or #key ~= 36 or type(value) ~= "boolean" then
			return
		end
		if lastShare[p] and clock() - lastShare[p] < 1 then
			Net.notice(p, "잠시 후 다시 시도해 주세요.")
			return
		end
		lastShare[p] = clock()
		local msg, approved = Pool.share(p, key, value)
		Accounts.send(p)
		Net.notice(p, msg, "quizConsent")
		payArtists(approved)
		return
	end
	if not Admin.allowed(p) then
		return
	end
	if action == "judge" then
		local row = reviews[p]
		if not row or key ~= row.ticket or type(value) ~= "boolean" then
			return
		end
		reviews[p] = nil
		local msg, approved = Pool.judge(p, row, value)
		Net.notice(p, msg)
		payArtists(approved)
	end
	local art, msg = Pool.inbox(p)
	if not ready(p) then
		return
	end
	reviews[p] = if art then art.row else nil
	if art then
		send(p, {
			phase = "review",
			token = art.row.ticket,
			pixels = art.pixels,
			mode = art.mode,
			source = art.source,
			topic = art.topic,
			flagged = art.row.status == "flagged",
		})
	else
		send(p, { phase = "empty", message = msg })
	end
end

-- Only called by the server after saving the author's own active reveal.
function Quiz.afterSave(p: Player, key: string)
	if p.Parent == Players and Accounts.canPlay(p) then
		manage(p, "share", key, true)
	end
end

local function handle(p: Player, action: any, key: any, value: any)
	if action == "share" and Accounts.canPlay(p) then
		local m = Play.current(p, key)
		if
			Play.inLobby(p)
			or (m and m.state == "Reveal" and clock() < m.deadline and not m.reported and not m.hidden[p.UserId])
		then
			manage(p, action, key, value)
		else
			Net.notice(p, "내 작품에서 출품 동의를 변경해 주세요.")
		end
		return
	end
	if not ready(p) then
		if action == "start" then
			problem(p, "프로필과 플레이 상태를 확인해 주세요.")
		end
		return
	end
	if action == "inspect" or action == "judge" then
		manage(p, action, key, value)
		return
	end
	local round = sessions[p]
	if action == "start" then
		if round and round.index == Q.Count and not round.paid and round.current.picked ~= nil then
			finish(p, round)
			return
		end
		if starts[p] and clock() < starts[p] + 2 then
			problem(p, "잠시 후 다시 시작해 주세요.")
			return
		end
		starts[p] = clock()
		round = Rules.new(token(), recent[p] or {})
		sessions[p] = round
		round.pool = Pool.candidates(p, roll, round.recent)
		ask(p, round)
		return
	end
	if not round or not round.current or round.current.token ~= key then
		return
	end
	local q = round.current
	if action == "answer" or action == "skip" then
		if Rules.pick(round, key, if action == "skip" then "" else value, clock(), action == "skip") then
			finish(p, round)
		end
	elseif action == "next" and q.picked ~= nil and round.index < Q.Count then
		ask(p, round)
	elseif action == "retry" and q.picked ~= nil and round.index == Q.Count then
		finish(p, round)
	elseif action == "report" and round.row then
		local row = round.row
		round.row = nil
		local ok = Pool.flag(row)
		Net.notice(
			p,
			if ok
				then "그림을 숨기고 재검토로 보냈어요."
				else "그림을 숨겼어요. 재검토 요청은 확인이 필요해요."
		)
		if q.picked == nil then
			-- Replace this question rather than giving a point or counting it as a mistake.
			round.index -= 1
			ask(p, round)
		else
			send(p, { phase = "hidden", token = q.token })
		end
	end
end

function Quiz.start()
	Net.listen("Quiz", function(p: Player, action: any, key: any, value: any)
		if action == "close" then
			local session = sessions[p]
			if session and (session.index < Q.Count or not session.current.picked or session.paid) then
				sessions[p] = nil
			end
			reviews[p] = nil
			return
		end
		if busy[p] then
			if action == "start" then
				problem(p, "이전 요청을 처리 중이에요. 잠시 후 다시 눌러 주세요.")
			end
			return
		end
		busy[p] = true
		local ok, err = pcall(handle, p, action, key, value)
		busy[p] = nil
		if not ok then
			warn("[HalfDraw] Quiz", err)
			problem(p, "문제를 가져오지 못했어요. 다시 시도해 주세요.")
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		sessions[p] = nil
		recent[p] = nil
		starts[p] = nil
		lastShare[p] = nil
		reviews[p] = nil
		busy[p] = nil
	end)
end
return Quiz
