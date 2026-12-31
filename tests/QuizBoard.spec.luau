--!strict
-- Runs the real plaza quiz with stand-ins for Roblox: who sees what, who earns, and when nothing happens.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Config = require("../src/shared/Config")
local Place = require("../src/shared/QuizPlaza")
local Topics = require("../src/shared/Topics")
local Theme = require("../src/shared/TopicRules")
local Rules = require("../src/server/QuizRules")
local Catalog = require("../src/server/QuizCatalog")
local Profiles = require("../src/server/ProfileRules")
local Net = require("../src/shared/NetContracts")
local Q, P = Config.Quiz, Config.QuizPlaza

local function spot(lx: number, lz: number): any
	local x, z = Place.out(lx, lz)
	return { X = x, Y = 3, Z = z }
end

local function setup(row: any): any
	local world: any = { now = 1000, sent = {}, online = {}, profiles = {}, listeners = {}, likes = 0, flags = 0 }
	local threads: { any } = {}
	local function spawn(fn: any, ...: any)
		local thread = coroutine.create(fn)
		local ok, wait = coroutine.resume(thread, ...)
		assert(ok, tostring(wait))
		if coroutine.status(thread) ~= "dead" then
			table.insert(threads, { thread = thread, at = world.now + wait })
		end
	end
	function world.run(seconds: number)
		local stop = world.now + seconds
		while world.now < stop do
			world.now += 0.1
			for i = #threads, 1, -1 do
				local item = threads[i]
				if item.at <= world.now then
					local ok, wait = coroutine.resume(item.thread)
					assert(ok, tostring(wait))
					if coroutine.status(item.thread) == "dead" then
						table.remove(threads, i)
					else
						item.at = world.now + wait
					end
				end
			end
		end
	end
	local players = { PlayerRemoving = { Connect = function() end } }
	function players:GetPlayers()
		local list = {}
		for _, p in pairs(world.online) do
			table.insert(list, p)
		end
		return list
	end
	function players:GetPlayerByUserId(id: number)
		return world.online[id]
	end
	local serial = 0
	local services: { [string]: any } = {
		Players = players,
		HttpService = {
			GenerateGUID = function()
				serial += 1
				return "show" .. serial
			end,
		},
		ReplicatedStorage = {
			WaitForChild = function()
				return { Config = "Config", QuizPlaza = "QuizPlaza" }
			end,
		},
	}
	local modules: { [string]: any } = {
		Config = Config,
		QuizPlaza = Place,
		QuizRules = Rules,
		Network = {
			listen = function(name, fn)
				world.listeners[name] = fn
			end,
			send = function(p, name, packet)
				assert(name == "QuizBoard")
				table.insert(world.sent, { id = p.UserId, packet = packet })
			end,
			notice = function() end,
		},
		ProfileService = {
			get = function(id)
				return world.profiles[id]
			end,
			update = function(id, change)
				local result = change(world.profiles[id])
				return result == "ok", result, world.profiles[id]
			end,
		},
		Accounts = {
			canPlay = function()
				return true
			end,
			send = function() end,
		},
		PlayService = {
			inLobby = function(p)
				return not p.busy
			end,
		},
		QuizPool = {
			shared = function(viewers)
				local list = if row
					then Catalog.crowd({ row }, viewers, 11, function(n)
						return n
					end, {})
					else {}
				if #list == 0 then
					return nil
				end
				return {
					pixels = "people",
					mode = 2,
					topic = row.topic,
					source = "people",
					row = row,
					profiles = world.profiles,
				}
			end,
			bot = function(topic)
				return { pixels = "bot", mode = 2, topic = topic, source = "bot" }
			end,
			like = function(_, n)
				world.likes += n
				return true
			end,
			flag = function()
				world.flags += 1
				return true
			end,
		},
	}
	local parent = setmetatable({}, {
		__index = function(_, name)
			return name
		end,
	})
	local source = fs.readFile("src/server/QuizBoardService.luau")
	local service: any = luau.load(source, {
		debugName = "QuizBoardService",
		environment = {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
			},
			workspace = {
				GetServerTimeNow = function()
					return world.now
				end,
			},
			script = { Parent = parent },
			require = function(name)
				return assert(modules[name], name)
			end,
			Random = {
				new = function()
					return {
						NextInteger = function()
							return 1
						end,
					}
				end,
			},
			task = {
				spawn = spawn,
				wait = function(n)
					coroutine.yield(n or 0)
				end,
			},
			os = os,
			math = math,
			table = table,
			next = next,
			pairs = pairs,
			ipairs = ipairs,
			pcall = pcall,
			tostring = tostring,
			warn = function(...)
				error(table.concat({ tostring((select(1, ...))), tostring((select(2, ...))) }, " "))
			end,
		},
	})()
	function world.join(id: number, place: any)
		local body: any = { Position = place }
		body.IsA = function()
			return true
		end
		local p: any = { UserId = id, body = body }
		p.Character = {
			FindFirstChild = function()
				return body
			end,
		}
		world.online[id] = p
		world.profiles[id] = world.profiles[id] or Profiles.make()
		return p
	end
	-- The last packet a player got, optionally of one phase.
	function world.last(id: number, phase: string?): any
		for i = #world.sent, 1, -1 do
			local item = world.sent[i]
			if item.id == id and (not phase or item.packet.phase == phase) then
				return item.packet
			end
		end
		return nil
	end
	service.start()
	return world
end

local function geometry()
	for i, pad in ipairs(Place.pads) do
		local at = spot(pad.x, pad.z)
		assert(Place.pad(at.X, at.Z) == i and Place.inside(at.X, at.Z))
		for j = 1, i - 1 do
			local other = Place.pads[j]
			assert(math.sqrt((pad.x - other.x) ^ 2 + (pad.z - other.z) ^ 2) > Place.reach * 2 + 1)
		end
		-- Every pad lies wholly on the floor and in front of the board.
		assert(math.sqrt(pad.x ^ 2 + pad.z ^ 2) + Place.reach < Place.radius)
		assert(pad.z - Place.reach > Place.board.z + 4)
	end
	assert(Place.pad(Place.x, Place.z) == 0)
	-- Nowhere near the arrival mat or the way to the two-player portal.
	assert(not Place.inside(0, 68) and not Place.inside(-58, -6) and not Place.inside(-51, 40))
end

local function money()
	local p = Profiles.make()
	for i = 1, 40 do
		assert(Rules.award(p, "a" .. i, 5) == "ok")
	end
	assert(p.coins == Q.Daily and Rules.today(p, 5) == Q.Daily)
	assert(Rules.award(p, "next", 6) == "ok" and p.coins == Q.Daily + Q.Coins)
	assert(Rules.award(p, "next", 6) == "ok" and p.coins == Q.Daily + Q.Coins)
	assert(Rules.award(p, "old", 5) ~= "ok")
	local artist = Profiles.make()
	assert(Rules.royalty(artist, "one", { 7, 8 }, 5) == "ok" and artist.coins == P.Like * 2)
	assert(Rules.royalty(artist, "one", { 7, 8 }, 5) == "ok" and artist.coins == P.Like * 2)
	for i = 1, 60 do
		assert(Rules.royalty(artist, "s" .. i, { 7, 100 + i }, 5) == "ok")
	end
	assert(artist.coins == P.AuthorDaily and (artist.stats.likes or 0) == 0)
	assert(artist.quizFame.from["7"] == Config.LikesPerPair)
	assert(Rules.royalty(artist, "quiet", {}, 6) == "ok" and artist.coins == P.AuthorDaily)
	assert(Rules.like(p, "art") == "ok" and Rules.like(p, "art") ~= "ok")
	for i = 1, P.LikeMemory + 5 do
		Rules.like(p, "art" .. i)
	end
	assert(#p.quizLikes == P.LikeMemory and Profiles.valid(p) and Profiles.valid(artist))
end

-- Four different answers of one kind, wherever the right one lands.
local function questions()
	local rng = 7
	local function roll(n: number): number
		rng = (rng * 16807) % 2147483647
		return rng % n + 1
	end
	for topic = 1, #Topics do
		local q = Rules.board(topic, 50, roll)
		local story = topic >= Theme.firstStory
		assert(#q.choices == 4 and q.choices[q.answer] == topic)
		assert(q.duration == (if story then P.StorySeconds else P.Seconds) and q.deadline == 50 + q.duration)
		for i, id in ipairs(q.choices) do
			assert((id >= Theme.firstStory) == story and (id >= Theme.firstFunny) == (topic >= Theme.firstFunny))
			assert(table.find(q.choices, id) == i)
		end
	end
	local recent, stories = {}, 0
	for _ = 1, 400 do
		local topic = Rules.plaza(recent, roll)
		assert(not table.find(recent, topic))
		stories += if topic >= Theme.firstStory then 1 else 0
		table.insert(recent, topic)
		if #recent > 10 then
			table.remove(recent, 1)
		end
	end
	assert(stories > 90 and stories < 190)
end

return function()
	assert(Net.QuizPlaza > 0 and Net.QuizBoard == 0)
	geometry()
	money()
	questions()
	local first, second = Place.pads[1], Place.pads[2]
	-- Nobody on the floor: no question, and somebody far away hears nothing.
	local quiet = setup(nil)
	quiet.join(1, { X = 0, Y = 3, Z = 68 })
	quiet.run(5)
	assert(#quiet.sent == 0)
	-- Two people and a bot picture. The answer stays on the server until the bell.
	local bots = setup(nil)
	bots.join(1, spot(first.x, first.z))
	bots.join(2, spot(second.x, second.z))
	bots.run(3)
	local ask = bots.last(1)
	assert(ask.phase == "question" and ask.pixels == "bot" and #ask.choices == 4 and ask.duration == P.StorySeconds)
	assert(ask.answer == nil and ask.picked == nil and ask.right == nil)
	-- Both have chosen, so the bell comes early. The picture is not sent again.
	bots.run(P.Look + P.Settled)
	local soon = bots.last(1)
	assert(soon.phase == "question" and soon.token == ask.token and soon.pixels == nil and soon.answer == nil)
	assert(soon.deadline < ask.deadline and soon.deadline >= bots.now)
	bots.run(P.Hurry)
	local won, lost = bots.last(1), bots.last(2)
	assert(won.phase == "result" and won.answer == 1 and won.paid == Q.Coins and won.players == 2 and won.right == 1)
	assert(won.pixels == nil and lost.paid == 0 and lost.picked == 2)
	assert(bots.profiles[1].coins == Q.Coins and bots.profiles[2].coins == 0)
	-- Bot pictures take no recommendations.
	bots.listeners.QuizPlaza(bots.online[1], "like", won.token)
	bots.run(P.Result)
	bots.online[2].body.Position = spot(0, 0)
	assert(bots.likes == 0 and bots.last(1).phase == "question" and bots.last(1).token ~= won.token)
	-- Somebody is still between the pads, so the full time runs.
	bots.run(P.Look + P.Settled + 1)
	assert(bots.last(1).phase == "question" and bots.last(1).deadline - bots.now > P.Hurry)
	-- Everybody walks off: the board rests and nobody is paid.
	bots.online[1].busy = true
	bots.online[2].body.Position = { X = 0, Y = 3, Z = 68 }
	bots.run(P.StorySeconds * 2)
	assert(bots.last(1).phase == "idle" and bots.last(2).phase == "idle" and bots.profiles[1].coins == Q.Coins)

	local function entry(): any
		return {
			id = "art",
			topic = 3,
			owners = { 1, 9 },
			grants = {},
			ticket = "t",
			at = 10,
			status = "approved",
			full = true,
		}
	end
	-- Artist 1 watches, 2 guesses and recommends, 9 is somewhere else.
	local people = setup(entry())
	people.join(1, spot(first.x, first.z))
	people.join(2, spot(first.x, first.z))
	people.profiles[9] = Profiles.make()
	people.run(2)
	assert(people.last(1).mine and not people.last(2).mine and people.last(2).source == "people")
	people.run(P.Look + P.Settled + P.Hurry)
	local shown = people.last(2)
	assert(shown.phase == "result" and shown.players == 1 and shown.paid == Q.Coins)
	assert(people.last(1).paid == 0 and people.profiles[1].coins == 0)
	people.listeners.QuizPlaza(people.online[1], "like", shown.token)
	people.listeners.QuizPlaza(people.online[2], "like", "stale")
	people.listeners.QuizPlaza(people.online[2], "like", shown.token)
	people.listeners.QuizPlaza(people.online[2], "like", shown.token)
	people.run(P.Result)
	assert(people.likes == 1)
	assert(people.profiles[1].coins == P.Like and people.profiles[9].coins == P.Like)
	-- A report clears the board for everybody, and pays nobody.
	local before = people.profiles[1].coins
	local again = people.last(2)
	assert(again.phase == "question")
	people.listeners.QuizPlaza(people.online[2], "report", again.token)
	people.run(1)
	assert(people.flags == 1 and people.last(1).phase == "pulled" and people.last(2).phase == "pulled")
	assert(people.profiles[1].coins == before)
	-- Alone with their own drawing, artists get a bot picture instead.
	local alone = setup(entry())
	alone.profiles[9] = Profiles.make()
	alone.join(1, spot(first.x, first.z))
	alone.run(2)
	assert(alone.last(1).source == "bot" and not alone.last(1).mine)
	-- A block in either direction covers the picture for somebody who walks up later.
	for _, way in ipairs({ { 9, 3 }, { 3, 9 } }) do
		local late = setup(entry())
		late.profiles[9] = Profiles.make()
		late.profiles[1] = Profiles.make()
		late.profiles[3] = Profiles.make()
		late.join(2, spot(first.x, first.z))
		late.run(2)
		late.profiles[way[1]].blocked[tostring(way[2])] = true
		late.join(3, spot(first.x, first.z))
		late.run(2)
		assert(late.last(3).hidden and late.last(3).pixels == nil)
		late.run(P.Look + P.Settled + P.Hurry)
		assert(late.profiles[3].coins == 0 and late.last(3).paid == 0)
	end
	-- A theme that was just shown waits its turn.
	local row = entry()
	local viewers = { [2] = Profiles.make() }
	local function roll(n: number): number
		return n
	end
	assert(#Catalog.crowd({ row }, viewers, 11, roll, {}) == 1)
	assert(#Catalog.crowd({ row }, viewers, 11, roll, { 3 }) == 0)
	-- Declined entries are only an id and a date.
	assert(#Catalog.crowd({ { id = "x", at = 10, status = "declined" }, row }, viewers, 11, roll, {}) == 1)
	row.status = "pending"
	assert(#Catalog.crowd({ row }, viewers, 11, roll, {}) == 0)
end
