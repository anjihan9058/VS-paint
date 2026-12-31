--!strict
-- One five-question game. Only the server keeps the source, solution and score.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Topics = if shared then require(shared.Topics) else require("../shared/Topics")
local Theme = if shared then require(shared.TopicRules) else require("../shared/TopicRules")
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Answer = if script then require(script.Parent.QuizAnswer) else require("./QuizAnswer")
local Q = Config.Quiz
local Language = if shared then require(shared.Language) else require("../shared/Language")
local Quiz = {}
-- The client can select only a shipped language, never a title or a correct answer.
local languages: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
function Quiz.registerLanguage(player: any, code: any)
	if languages[player] == nil then
		languages[player] = if Language.supports(code) then code else "ko"
	end
end
function Quiz.language(player: any): string
	return languages[player] or "ko"
end
function Quiz.title(player: any, topic: number): string
	return Language.topics(languages[player])[topic]
end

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
local function group(id: number): number
	return if Theme.isStory(id) then 1 elseif id >= Theme.firstFunny then 2 else 3
end

function Quiz.bot(round: any, roll: (number) -> number, wanted: number?): number
	local groups: { { number } } = { {}, {}, {}, {}, {}, {} }
	for id = 1, #Topics do
		if not round.used[id] and Theme.fits(id, 2) then
			table.insert(groups[group(id) + (if table.find(round.recent, id) then 3 else 0)], id)
		end
	end
	local toss = roll(100)
	local preferred = wanted or if round.index == 0 or toss <= 65 then 1 elseif toss <= 94 or round.simple then 2 else 3
	for _, i in ipairs({ preferred, 1, 2, 4, 5, 3, 6 }) do
		local pool = groups[i]
		if #pool > 0 then
			return pool[roll(#pool)]
		end
	end
	error("No unused quiz topics")
end

function Quiz.seconds(topic: number): number
	return if Theme.isStory(topic)
		then Q.StorySeconds
		elseif Answer.length(Topics[topic]) >= 5 then Q.PhraseSeconds
		else Q.Seconds
end

function Quiz.ask(round: any, topic: number, source: string, token: string, now: number, player: any?)
	assert(round.index < Q.Count and not round.used[topic] and Topics[topic])
	local title = Quiz.title(player, topic)
	local length = Answer.length(title)
	local duration = Quiz.seconds(topic)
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
		title = title,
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
	q.correct = not expired and not skip and Answer.matches(q.title, guess)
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
		hint = if not q.picked then Answer.hint(q.title, 0) else nil,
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

-- The guesses a bot makes while the clock runs. They get warmer, and stop short of the answer.
function Quiz.warm(duration: number, roll: (number) -> number): { { at: number, near: number } }
	local steps = {}
	-- Some write at once and some look for a long time. The next try can follow right away or much later.
	local near = 8 + roll(48)
	local at = duration * (0.09 + roll(30) / 100)
	for i = 1, 1 + roll(3) do
		if i > 2 and at > duration * 0.95 then
			break
		end
		table.insert(steps, { at = at, near = near })
		near = math.min(94 + i, near + 2 + roll(34))
		at += duration * (0.05 + roll(30) / 100)
	end
	return steps
end

-- What a bot draws there. Stories are fun but slow to read, so they take turns with the short funny themes.
function Quiz.plaza(recent: { number }, roll: (number) -> number): number
	local toss = roll(100)
	local story = Config.QuizPlaza.StoryPercent
	return Quiz.bot({ used = {}, recent = recent }, roll, if toss <= story then 1 elseif toss <= 94 then 2 else 3)
end

-- The first right answer to one plaza question. It shares the daily limit and the receipts with the private quiz.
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
		local amount = math.max(0, math.min(Q.Daily - record.earned, Config.QuizPlaza.First))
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

-- What an artist earns from the recommendations of one showing, which is `key`. Being picked for the quiz is paid
-- once per drawing when it is adopted, so being shown again adds nothing by itself.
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
	local amount = 0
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
