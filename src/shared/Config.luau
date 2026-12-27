--!strict
-- Only client-visible rules here. Commerce, permissions and rollout flags live on the server.
return table.freeze({
	Version = 1,
	Width = 128,
	Prepare = 3,
	Draw = table.freeze({ [2] = 35, [4] = 45 }),
	Finalizing = 0.35,
	Reveal = 15,
	SuggestAfter = 12,
	Flush = 0.1,
	RecentTopics = 8,
	MaxSaved = 20,
	BlockLimit = 100,
	Reward = 10,
	Reactions = table.freeze({ "laugh", "love", "clap" }),
	Reasons = table.freeze({ "부적절한 그림", "개인정보", "괴롭힘", "기타 위반" }),
})
