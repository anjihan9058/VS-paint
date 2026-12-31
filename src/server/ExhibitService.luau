--!strict
-- Chooses what hangs in the Hall of Fame and hands every player the pictures once. Only drawings that all their
-- artists entered and a reviewer approved get here, and they come down when any of that changes.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Config = require(shared.Config)
local Net = require(script.Parent.Network)
local Profile = require(script.Parent.ProfileService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Rules = require(script.Parent.QuizRules)
local Pool = require(script.Parent.QuizPool)

local Exhibit = {}
local E = Config.Exhibit
type Piece = { id: string, row: any, art: any, names: { string }, checked: number }
local pieces: { [string]: Piece } = {}
local walls: { best: { any }, week: { any } } = { best = {}, week = {} }
-- Raised whenever the walls change, so each player is told once per change.
local version = 1
local told: { [Player]: string } = {}
local given: { [Player]: { [string]: boolean } } = {}
local hidden: { [Player]: { [string]: boolean } } = {}
local reports: { [Player]: number } = {}
local liking: { [Player]: boolean } = {}
local pulled: { [string]: boolean } = {}
local votes: { [string]: { row: any, count: number } } = {}
local names: { [number]: string } = {}

local function nameOf(id: number): string
	local player = Players:GetPlayerByUserId(id)
	if player then
		names[id] = player.DisplayName
	end
	if not names[id] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "작가"
		end
		names[id] = name
	end
	return names[id]
end

-- A withdrawal, a new review or a report changes the ticket, so it can never bring back an old picture.
local function keyOf(row: any): string
	return row.id .. "/" .. row.ticket
end

local function pieceFor(row: any, now: number): Piece?
	local key = keyOf(row)
	if pulled[key] then
		return nil
	end
	local piece = pieces[key]
	if not piece or now - piece.checked >= E.Recheck then
		local art = Pool.exhibit(row)
		if not art then
			pieces[key] = nil
			return nil
		end
		local credits = {}
		for _, id in ipairs(row.owners) do
			if row.named and table.find(row.named, id) then
				table.insert(credits, nameOf(id))
			end
		end
		-- The decoded picture was only needed for the check.
		art.pixels = nil
		piece = { id = row.id, row = row, art = art, names = credits, checked = now }
		pieces[key] = piece
	end
	piece.row = row
	return piece
end

local function choose(rows: { any }, count: number, now: number, value: (any) -> number): { any }
	local list = {}
	for i, row in ipairs(rows) do
		-- A few more than fit, in case some can no longer be shown.
		if #list >= count or i > count + 5 then
			break
		end
		local piece = pieceFor(row, now)
		if piece then
			table.insert(list, { piece = piece, likes = value(row) })
		end
	end
	return list
end

local function signature(list: { any }): string
	local parts = {}
	for _, item in ipairs(list) do
		table.insert(parts, keyOf(item.piece.row) .. item.likes .. table.concat(item.piece.names, ","))
	end
	return table.concat(parts, ";")
end

local function refresh()
	local best, week = Pool.ranked()
	-- When the list cannot be read, what hangs there stays a little longer.
	if not best then
		return
	end
	local now = os.time()
	local fresh = {
		best = choose(best, E.Best, now, function(row)
			return row.likes
		end),
		week = choose(week, E.Week, now, function(row)
			return row.weekLikes
		end),
	}
	local before = signature(walls.best) .. "|" .. signature(walls.week)
	walls = fresh
	if before ~= signature(fresh.best) .. "|" .. signature(fresh.week) then
		version += 1
	end
	local used = {}
	for _, list in pairs(fresh) do
		for _, item in ipairs(list) do
			used[keyOf(item.piece.row)] = true
		end
	end
	for key in pairs(pieces) do
		if not used[key] then
			pieces[key] = nil
		end
	end
	-- Clients drop what leaves the walls, so it has to be sent again if it returns.
	for _, got in pairs(given) do
		for key in pairs(got) do
			if not used[key] then
				got[key] = nil
			end
		end
	end
end

local function mine(piece: Piece, p: Player): boolean
	return table.find(piece.row.owners, p.UserId) ~= nil
end

-- A block in either direction, or this player's own report.
local function covered(piece: Piece, p: Player): boolean
	if hidden[p] and hidden[p][piece.id] then
		return true
	end
	if mine(piece, p) then
		return false
	end
	local viewer = Profile.get(p.UserId)
	for _, id in ipairs(piece.row.owners) do
		local artist = Profile.get(id) or piece.art.profiles[id]
		if not viewer or viewer.blocked[tostring(id)] or (artist and artist.blocked[tostring(p.UserId)]) then
			return true
		end
	end
	return false
end

local function liked(piece: Piece, p: Player): boolean
	local profile = Profile.get(p.UserId)
	return profile ~= nil and profile.quizLikes ~= nil and table.find(profile.quizLikes, piece.id) ~= nil
end

local function view(list: { any }, p: Player): { any }
	local rows = {}
	for i, item in ipairs(list) do
		local piece = item.piece
		if covered(piece, p) then
			rows[i] = { hidden = true }
		else
			rows[i] = {
				id = piece.id,
				topic = piece.art.topic,
				mode = piece.art.mode,
				source = piece.art.source,
				names = piece.names,
				likes = item.likes,
				mine = mine(piece, p),
				liked = liked(piece, p),
			}
		end
	end
	return rows
end

-- What a player should know right now. Blocking somebody changes it as well as a change on the walls.
local function stateKey(p: Player): string
	local profile = Profile.get(p.UserId)
	return version .. "/" .. (if profile then profile.revision else 0)
end

local function deliver(p: Player)
	local key = stateKey(p)
	if told[p] ~= key then
		told[p] = key
		Net.send(p, "ExhibitState", { best = view(walls.best, p), week = view(walls.week, p) })
	end
	-- One picture per turn and player. A full wall takes a few seconds and never crowds out the game.
	local got = given[p] or {}
	given[p] = got
	for _, list in ipairs({ walls.best, walls.week }) do
		for _, item in ipairs(list) do
			local piece = item.piece
			local picture = keyOf(piece.row)
			if covered(piece, p) then
				got[picture] = nil
			elseif not got[picture] then
				got[picture] = true
				Net.send(p, "ExhibitArt", piece.id, piece.art.encoded)
				return
			end
		end
	end
end

local function flush()
	local list = {}
	for _, vote in pairs(votes) do
		table.insert(list, vote)
	end
	if #list == 0 then
		return
	end
	votes = {}
	if not Pool.cheer(list) then
		-- An entry that is gone needs no vote. After a failed request the next flush tries again.
		for _, vote in ipairs(list) do
			local key = keyOf(vote.row)
			vote.tries = (vote.tries or 0) + 1
			if vote.tries < 4 then
				local newer = votes[key]
				votes[key] = vote
				vote.count += if newer then newer.count else 0
			end
		end
	end
end

local function find(id: any): (Piece?, { any })
	local items = {}
	local piece: Piece? = nil
	for _, list in ipairs({ walls.best, walls.week }) do
		for _, item in ipairs(list) do
			if item.piece.id == id then
				piece = item.piece
				table.insert(items, item)
			end
		end
	end
	return piece, items
end

local function pay(piece: Piece, voter: number)
	local day = Rules.day(os.time())
	for _, id in ipairs(piece.row.owners) do
		local gain = 0
		local ok = Profile.update(id, function(profile)
			local before = profile.coins
			local result = Rules.royalty(profile, "hall/" .. piece.id .. "/" .. voter, { voter }, day)
			gain = profile.coins - before
			return result
		end)
		local artist = Players:GetPlayerByUserId(id)
		if ok and artist then
			Accounts.send(artist)
			if gain > 0 and Play.inLobby(artist) then
				Net.notice(artist, "전당에 걸린 내 그림이 추천을 받았어요!  +" .. gain .. "코인")
			end
		end
	end
end

local function like(p: Player, piece: Piece)
	if liking[p] then
		return
	end
	if liked(piece, p) then
		Net.notice(p, "이미 추천한 그림이에요.")
		return
	end
	liking[p] = true
	local ok, message = Profile.update(p.UserId, function(profile)
		return Rules.like(profile, piece.id)
	end)
	liking[p] = nil
	if not ok then
		Net.notice(p, message)
		-- The button already shows a vote on that player's screen. Tell them how it really is.
		told[p] = nil
		return
	end
	local key = keyOf(piece.row)
	local vote = votes[key] or { row = piece.row, count = 0 }
	vote.count += 1
	votes[key] = vote
	local _, items = find(piece.id)
	for _, item in ipairs(items) do
		item.likes += 1
	end
	version += 1
	Net.notice(p, "추천 완료! 그린 사람에게 코인이 가요.")
	pay(piece, p.UserId)
end

local function report(p: Player, piece: Piece)
	local used = reports[p] or 0
	if used >= E.Reports then
		Net.notice(p, "신고를 많이 해서 이 그림은 내 화면에서만 숨겼어요.")
	end
	hidden[p] = hidden[p] or {}
	hidden[p][piece.id] = true
	told[p] = nil
	if used >= E.Reports then
		return
	end
	reports[p] = used + 1
	-- Down for everybody at once. The entry waits for another review, as in the quizzes.
	pulled[keyOf(piece.row)] = true
	for _, list in ipairs({ walls.best, walls.week }) do
		for i = #list, 1, -1 do
			if list[i].piece == piece then
				table.remove(list, i)
			end
		end
	end
	version += 1
	local ok = Pool.flag(piece.row)
	Net.notice(
		p,
		if ok
			then "그림을 내리고 재검토로 보냈어요."
			else "그림을 내렸어요. 재검토 요청은 확인이 필요해요."
	)
end

local function act(p: Player, action: any, id: any)
	if type(id) ~= "string" or not Accounts.canPlay(p) or not Play.inLobby(p) then
		return
	end
	local piece = find(id)
	if not piece or mine(piece, p) or covered(piece, p) then
		return
	end
	if action == "like" then
		like(p, piece)
	elseif action == "report" then
		report(p, piece)
	end
end

function Exhibit.start()
	Net.listen("Exhibit", act)
	Players.PlayerRemoving:Connect(function(p)
		told[p] = nil
		given[p] = nil
		hidden[p] = nil
		reports[p] = nil
		liking[p] = nil
	end)
	game:BindToClose(flush)
	task.spawn(function()
		local clock = 0
		while true do
			if clock % E.Refresh == 0 then
				local ok, reason = pcall(function()
					flush()
					refresh()
				end)
				if not ok then
					warn("[HalfDraw] Exhibit", reason)
				end
			elseif clock % 10 == 0 then
				pcall(flush)
			end
			task.wait(1)
			clock += 1
		end
	end)
	task.spawn(function()
		while true do
			for _, p in ipairs(Players:GetPlayers()) do
				if Profile.get(p.UserId) and Play.inLobby(p) then
					deliver(p)
				end
			end
			task.wait(0.35)
		end
	end)
end

return Exhibit
