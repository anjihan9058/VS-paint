--!strict
-- Only client-visible rules here. Commerce, permissions and rollout flags live on the server.
return table.freeze({
	Version = 1,
	Width = 128, -- Each player's square. The joined image is 256 pixels wide.
	Prepare = 3,
	Draw = table.freeze({ [2] = 35, [4] = 45 }),
	Finalizing = 0.35,
	Reveal = 15,
	-- Seconds in the queue before bots take the seats nobody claimed. The very first round starts sooner.
	FirstWait = 4,
	FillWait = 10,
	Flush = 0.1,
	RecentTopics = 8,
	MaxSaved = 20,
	BlockLimit = 100,
	Reward = 10,
	ChallengeBonus = 5,
	LikeCoins = 3,
	LikesPerPair = 3,
	BoardSize = 10,
	TrySeconds = 25,
	TryAgain = 300,
	Reactions = table.freeze({ "laugh", "love", "clap" }),
	Reasons = table.freeze({ "부적절한 그림", "개인정보", "괴롭힘", "기타 위반" }),
})
