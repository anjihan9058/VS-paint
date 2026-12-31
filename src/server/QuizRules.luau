--!strict
-- One five-question game. Only the server keeps the source, solution and score.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Topics = if shared then require(shared.Topics) else require("../shared/Topics")
local Theme = if shared then require(shared.TopicRules) else require("../shared/TopicRules")
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Answer = if script then require(script.Parent.QuizAnswer) else require("./QuizAnswer")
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

-- Player art has priority. For empty seats start with a story and rarely use a simple noun.
function Quiz.bot(round: any, roll: (number) -> number): number
	local groups: { { number } } = { {}, {}, {}, {}, {}, {} }
	for id = 1, #Topics do
		if not round.used[id] and Theme.fits(id, 2) then
			local group = if id >= Theme.firstStory then 1 elseif id >= Theme.firstFunny then 2 else 3
			if table.find(round.recent, id) then
				group += 3
			end
			table.insert(groups[group], id)
		end
	end
	local toss = roll(100)
	local preferred = if round.index == 0 or toss <= 65 then 1 elseif toss <= 94 or round.simple then 2 else 3
	for _, group in ipairs({ preferred, 1, 2, 4, 5, 3, 6 }) do
		local pool = groups[group]
		if #pool > 0 then
			return pool[roll(#pool)]
		end
	end
	error("No unused quiz topics")
end

function Quiz.ask(round: any, topic: number, source: string, token: string, now: number)
	assert(round.index < Q.Count and not round.used[topic] and Topics[topic])
	local length = Answer.length(Topics[topic])
	local duration = if topic >= Theme.firstStory
		then Q.StorySeconds
		elseif length >= 5 then Q.PhraseSeconds
		else Q.Seconds
	if topic < Theme.firstFunny then
		round.simple = true
	end
	round.index += 1
	round.used[topic] = true
	table.insert(round.recent, topic)
	if #round.recent > Q.Count * 2 then
		table.remove(round.recent, 1)
	end
	round.current = {
		topic = topic,
		token = token,
		source = source,
		length = length,
		duration = duration,
		deadline = now + duration,
	}
end

function Quiz.pick(round: any, token: any, guess: any, now: number, skip: boolean?): boolean
	local q = round.current
	if not q or q.token ~= token or q.picked ~= nil or not Answer.valid(guess) then
		return false
	end
	local expired = now >= q.deadline
	if not expired and not skip and Answer.length(guess) == 0 then
		return false
	end
	q.picked = true
	q.timedOut = expired
	q.skipped = not expired and skip == true
	q.correct = not expired and not skip and Answer.matches(Topics[q.topic], guess)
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
		length = q.length,
		duration = q.duration,
		hint = if not q.picked then Answer.hint(Topics[q.topic], 0) else nil,
		deadline = q.deadline,
		source = q.source,
		score = round.score,
		streak = round.streak,
		best = round.best,
		history = table.clone(round.history),
		picked = q.picked,
		correct = q.correct,
		timedOut = q.timedOut,
		skipped = q.skipped,
		answer = if q.picked then q.topic else nil,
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

return table.freeze(Quiz)
