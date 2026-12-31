--!strict
-- RemoteEvent direction and per-player sustained inbound calls/second. Zero is server-only.
return table.freeze({
	Hello = 0.5, -- first hello locks a supported language for this session; legacy clients default to ko.
	Quiz = 3, -- answer(questionId, rawGuess), skip(questionId), share(workId, consent)
	QuizState = 0, -- question and hints only carry clues. Results use the fixed topic ID.
	QuizPlaza = 2, -- visit(), guess(token, rawGuess), like(token), report(token), react(index)
	QuizBoard = 0, -- clues, scores in percent, points and reactions. Nobody's typed text goes to anybody else.
	Exhibit = 2, -- like(workId), report(workId)
	ExhibitState = 0, -- what hangs in the hall for this player
	ExhibitArt = 0, -- workId, encoded picture; one at a time
	QueueJoin = 1,
	QueueLeave = 2,
	ExitMatch = 2,
	StrokeBatch = 16,
	SetReady = 3,
	React = 4,
	Recommend = 2,
	TryOn = 1,
	Report = 0.5,
	Block = 1,
	Flag = 1,
	SaveArtwork = 0.5, -- current work ID, optional explicit quiz opt-in (default false)
	DeleteArtwork = 0.5,
	OpenArtwork = 2,
	Shop = 2,
	Admin = 3, -- includes wear(itemId, on): a look that is never saved
	Menu = 0,
	Queues = 0,
	MatchState = 0,
	StrokeAck = 0,
	RevealResult = 0,
	Reactions = 0,
	Votes = 0,
	Hall = 0,
	Trial = 0,
	Profile = 0,
	Artwork = 0,
	AdminState = 0,
	Notice = 0,
})
