--!strict
-- One five-question game. Only the server keeps the source, solution and score.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Topics = if shared then require(shared.Topics) else require("../shared/Topics")
local Theme = if shared then require(shared.TopicRules) else require("../shared/TopicRules")
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Q = Config.Quiz
local Quiz = {}

function Quiz.new(id: string, recent: { number }): any
	return {
		id = id,
		used = {},
		recent = table.clone(recent),
		score = 0,
		index = 0,
		streak = 0,
		best = 0,
		history = {},
	}
end

local function swapPick(pool: { number }, roll: (number) -> number): number
	local i = roll(#pool)
	local selected = pool[i]
	pool[i] = pool[#pool]
	table.remove(pool)
	return selected
end

-- Keep bot questions distinct from both human entries and earlier bot questions.
function Quiz.bot(round: any, roll: (number) -> number): number
	local new, old = {}, {}
	for id = 1, Theme.firstFunny - 1 do
		if not round.used[id] and Theme.fits(id, 2) then
			table.insert(if table.find(round.recent, id) then old else new, id)
		end
	end
	-- A large sequence of reports can exhaust the simple subjects without advancing the score.
	if #new == 0 and #old == 0 then
		for id = Theme.firstFunny, #Topics do
			if not round.used[id] and Theme.fits(id, 2) then
				table.insert(new, id)
			end
		end
	end
	return swapPick(if #new > 0 then new else old, roll)
end

function Quiz.ask(round: any, topic: number, source: string, token: string, now: number, roll: (number) -> number)
	assert(round.index < Q.Count and not round.used[topic] and Topics[topic])
	local others, labels = {}, { [Topics[topic]] = true }
	for i, label in ipairs(Topics) do
		if (i >= Theme.firstFunny) == (topic >= Theme.firstFunny) and not labels[label] then
			table.insert(others, i)
			labels[label] = true
		end
	end
	local answer = roll(4)
	local options = {}
	for i = 1, 4 do
		options[i] = if i == answer then topic else swapPick(others, roll)
	end
	round.index += 1
	round.used[topic] = true
	table.insert(round.recent, topic)
	if #round.recent > Q.Count * 2 then
		table.remove(round.recent, 1)
	end
	round.current = {
		topic = topic,
		answer = answer,
		options = options,
		token = token,
		source = source,
		deadline = now + Q.Seconds,
	}
end

function Quiz.pick(round: any, token: any, choice: any, now: number): boolean
	local q = round.current
	if
		not q
		or q.token ~= token
		or q.picked ~= nil
		or type(choice) ~= "number"
		or choice % 1 ~= 0
		or choice < 0
		or choice > 4
	then
		return false
	end
	if choice == 0 and now < q.deadline then
		return false
	end
	q.picked = if now >= q.deadline then 0 else choice
	q.correct = q.picked == q.answer
	if q.correct then
		round.score += 1
		round.streak += 1
		round.best = math.max(round.best, round.streak)
	else
		round.streak = 0
	end
	table.insert(round.history, q.correct)
	return true
end

function Quiz.view(round: any): any
	local q = round.current
	local packet = {
		phase = if q.picked ~= nil then "result" else "question",
		index = round.index,
		token = q.token,
		choices = table.clone(q.options),
		deadline = q.deadline,
		source = q.source,
		score = round.score,
		streak = round.streak,
		best = round.best,
		history = table.clone(round.history),
		picked = q.picked,
		answer = if q.picked ~= nil then q.answer else nil,
	}
	return packet
end

function Quiz.day(timestamp: number): number
	return math.floor((timestamp + 32400) / 86400)
end

function Quiz.today(profile: any, day: number): number
	local record = profile.quiz
	return if record and record.day == day then record.earned else 0
end

function Quiz.value(score: number): number
	return score * Q.Coins + (if score == Q.Count then Q.Perfect else 0)
end

-- Profile.update may call the transform more than once. Store the receipt and the money together.
function Quiz.pay(profile: any, round: any, day: number): string
	if #round.history ~= Q.Count or round.index ~= Q.Count then
		return "퀴즈를 끝까지 풀어 주세요."
	end
	local record = profile.quiz
	if record and record.day > day then
		return "날짜가 바뀌었어요. 새 퀴즈를 시작해 주세요."
	end
	if not record or record.day ~= day then
		record = { day = day, earned = 0, receipts = {} }
		profile.quiz = record
	end
	if record.receipts[round.id] ~= nil then
		return "ok"
	end
	local amount = math.max(0, math.min(Q.Daily - record.earned, Quiz.value(round.score)))
	if amount > 0 then
		record.earned += amount
		record.receipts[round.id] = amount
		profile.coins += amount
	end
	return "ok"
end

-- One correct answer on the plaza pads. It shares the daily limit and the receipts with the private quiz.
function Quiz.award(profile: any, key: string, day: number): string
	local record = profile.quiz
	if record and record.day > day then
		return "날짜가 바뀌었어요."
	end
	if not record or record.day ~= day then
		record = { day = day, earned = 0, receipts = {} }
		profile.quiz = record
	end
	if record.receipts[key] == nil then
		local amount = math.max(0, math.min(Q.Daily - record.earned, Q.Coins))
		if amount > 0 then
			record.earned += amount
			record.receipts[key] = amount
			profile.coins += amount
		end
	end
	return "ok"
end

-- Everybody recommends a drawing once, however often it comes up.
function Quiz.like(profile: any, art: string): string
	local list = profile.quizLikes or {}
	if table.find(list, art) then
		return "이미 추천한 그림이에요."
	end
	if #list >= Config.QuizPlaza.LikeMemory then
		table.remove(list, 1)
	end
	table.insert(list, art)
	profile.quizLikes = list
	return "ok"
end

-- What an artist earns once their drawing has been played in the plaza. `key` belongs to that one showing.
function Quiz.royalty(profile: any, key: string, voters: { number }, day: number): string
	local P = Config.QuizPlaza
	local record = profile.quizFame
	if record and record.day > day then
		return "날짜가 바뀌었어요."
	end
	if not record or record.day ~= day then
		record = { day = day, earned = 0, from = {}, receipts = {} }
		profile.quizFame = record
	end
	if record.receipts[key] ~= nil then
		return "ok"
	end
	local amount = P.Post
	for _, voter in ipairs(voters) do
		-- The same daily limit per pair as recommendations after a round.
		local from = tostring(voter)
		local used = record.from[from] or 0
		if used < Config.LikesPerPair then
			record.from[from] = used + 1
			amount += P.Like
		end
	end
	amount = math.max(0, math.min(P.AuthorDaily - record.earned, amount))
	if amount > 0 then
		record.earned += amount
		record.receipts[key] = amount
		profile.coins += amount
	end
	return "ok"
end

return table.freeze(Quiz)
