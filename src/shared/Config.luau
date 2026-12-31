--!strict
-- Only client-visible rules here. Commerce, permissions and rollout flags live on the server.
return table.freeze({
	Version = 1,
	Width = 128, -- Each player's square. The joined image is 256 pixels wide.
	Prepare = 3,
	-- Drawing seconds by theme difficulty, for two and four players alike. See TopicRules.
	Draw = table.freeze({ easy = 25, hard = 60 }),
	-- Keep short prompts playful. Long rounds mostly use full story scenes.
	HardPercent = 65,
	StoryPercent = 65,
	FunnyPercent = table.freeze({ easy = 80, hard = 97 }),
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
	Quiz = table.freeze({
		Count = 5,
		Seconds = 15,
		PhraseSeconds = 25,
		StorySeconds = 60,
		Coins = 3,
		Perfect = 5,
		Daily = 60,
		ArtistCoins = 5,
	}),
	-- The shared quiz in the plaza. Everybody types; only the first right answer earns coins, within Quiz.Daily.
	-- Once somebody has it, the others get Hurry more seconds. Bots fill the desks up to Fill guessers, and only come close.
	-- Artists get their adoption bonus once (Quiz.ArtistCoins) and here Like coins per recommendation, up to AuthorDaily.
	QuizPlaza = table.freeze({
		Seconds = 25,
		StoryPercent = 25,
		StoryNear = 85,
		First = 5,
		Fill = 4,
		Hurry = 6,
		-- The show after each question: answers held up, the winners on the stage, then the ranking.
		-- With nobody right there is no stage.
		Reveal = 3.4,
		Stage = 3.2,
		Result = 12,
		Missed = 9,
		-- Points only rank people until they leave. First, second, third, later, and close without being right.
		Points = table.freeze({ 100, 70, 50 }),
		Later = 30,
		Close = 10,
		CloseNear = 75,
		-- How often, out of a hundred, somebody filling a seat gets it too once a person has been first.
		Follow = 35,
		React = 1,
		Gap = 0.6,
		Tries = 40,
		Like = 3,
		AuthorDaily = 60,
		LikeMemory = 120,
	}),
	-- Drawings in the Hall of Fame. Frames on the walls, entries kept past the quiz's thirty days, seconds between
	-- looks at the shared list, and seconds before a drawing's consent and reports are checked in full again.
	Exhibit = table.freeze({ Best = 9, Week = 6, Keep = 12, Refresh = 60, Recheck = 600, Reports = 5 }),
	ChallengeBonus = 5,
	LikeCoins = 3,
	LikesPerPair = 3,
	BoardSize = 10,
	TrySeconds = 25,
	TryAgain = 300,
	Reactions = table.freeze({ "laugh", "love", "clap" }),
	Reasons = table.freeze({ "부적절한 그림", "개인정보", "괴롭힘", "기타 위반" }),
})
