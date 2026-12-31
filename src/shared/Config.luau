--!strict
-- Only client-visible rules here. Commerce, permissions and rollout flags live on the server.
return table.freeze({
	Version = 1,
	Width = 128, -- Each player's square. The joined image is 256 pixels wide.
	Prepare = 3,
	-- Drawing seconds by theme difficulty, for two and four players alike. See TopicRules.
	Draw = table.freeze({ easy = 25, hard = 60 }),
	-- Leave short rounds mostly for simple objects. Use scenes for nearly every long round.
	FunnyPercent = table.freeze({ easy = 40, hard = 95 }),
	Finalizing = 0.35,
	Reveal = 15,
	-- Seconds in the queue before bots take the seats nobody claimed. The very first round starts sooner.
	FirstWait = 3,
	FillWait = 10,
	Flush = 0.1,
	RecentTopics = 8,
	MaxSaved = 20,
	BlockLimit = 100,
	Reward = 10,
	Quiz = table.freeze({ Count = 5, Seconds = 15, Coins = 3, Perfect = 5, Daily = 60 }),
	-- The shared quiz in the plaza. Answers there earn Quiz.Coins and count towards Quiz.Daily.
	-- Once everybody has stood on a pad for Settled seconds (Look longer without moving), the bell rings Hurry seconds later.
	-- Artists earn when people play their drawing and again for each recommendation, up to AuthorDaily.
	QuizPlaza = table.freeze({
		Settled = 3,
		Look = 5,
		Hurry = 3,
		Result = 7,
		Post = 3,
		Like = 3,
		AuthorDaily = 60,
		LikeMemory = 120,
	}),
	ChallengeBonus = 5,
	LikeCoins = 3,
	LikesPerPair = 3,
	BoardSize = 10,
	TrySeconds = 25,
	TryAgain = 300,
	Reactions = table.freeze({ "laugh", "love", "clap" }),
	Reasons = table.freeze({ "부적절한 그림", "개인정보", "괴롭힘", "기타 위반" }),
})
