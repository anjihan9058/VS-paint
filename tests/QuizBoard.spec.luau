--!strict
-- Runs the real plaza quiz with stand-ins for Roblox: who sees what, who earns, and when nothing happens.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Config = require("../src/shared/Config")
local Place = require("../src/shared/QuizPlaza")
local Topics = require("../src/shared/Topics")
local Theme = require("../src/shared/TopicRules")
local Answer = require("../src/server/QuizAnswer")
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
	local world: any =
		{ now = 1000, sent = {}, faces = {}, online = {}, profiles = {}, listeners = {}, likes = 0, flags = 0 }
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
				return {
					Config = "Config",
					QuizPlaza = "QuizPlaza",
					Topics = "Topics",
					TopicRules = "TopicRules",
				}
			end,
		},
	}
	local modules: { [string]: any } = {
		Config = Config,
		QuizPlaza = Place,
		QuizRules = Rules,
		Topics = Topics,
		TopicRules = Theme,
		QuizAnswer = Answer,
		PlazaQuiz = {
			names = { "가", "나", "다" },
			arrange = function(places)
				world.places = places
			end,
			taken = function()
				return false
			end,
			sit = function(desk)
				world.sat = desk
			end,
		},
		Network = {
			listen = function(name, fn)
				world.listeners[name] = fn
			end,
			send = function(p, name, packet)
				assert(name == "QuizBoard")
				local list = if packet.phase == "react" then world.faces else world.sent
				table.insert(list, { id = p.UserId, packet = packet })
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
			coroutine = coroutine,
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
		local p: any = { UserId = id, body = body, Parent = players, DisplayName = "P" .. id }
		p.Character = {
			FindFirstChild = function()
				return body
			end,
			FindFirstChildOfClass = function()
				return { Sit = false }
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
	assert(#Place.desks == #Place.colors)
	for i, desk in ipairs(Place.desks) do
		local at = spot(desk.x, desk.z)
		assert(Place.desk(at.X, at.Z) == i and Place.inside(at.X, at.Z))
		for j = 1, i - 1 do
			local other = Place.desks[j]
			assert(math.sqrt((desk.x - other.x) ^ 2 + (desk.z - other.z) ^ 2) > Place.reach * 2 + 1)
		end
		-- Every stool and table is on the floor and clear of the stage.
		assert(math.sqrt(desk.x ^ 2 + desk.z ^ 2) + 6 < Place.radius)
		assert(desk.z - 8 > Place.board.z + 8)
	end
	-- Nowhere near the arrival mat or the way to the two-player portal.
	assert(not Place.inside(0, 68) and not Place.inside(-58, -6) and not Place.inside(-51, 40))
end

local function likeness()
	assert(Answer.near("우주인", "우주인") == 100 and Answer.near("우주인", " 우주 인 ") == 100)
	local close, far = Answer.near("우주인", "우주선"), Answer.near("우주인", "고양이")
	assert(close > 60 and close < 100 and far < close)
	assert(Answer.near("고래밥", "고래") > Answer.near("고래밥", "나무"))
	assert(Answer.near("우주인", "") == 0 and Answer.near("우주인", string.rep("가", 80)) <= 10)
	-- A bot gets warmer and never gets it.
	local seed = 3
	local function roll(n: number): number
		seed = (seed * 16807) % 2147483647
		return seed % n + 1
	end
	for _ = 1, 200 do
		local steps = Rules.warm(25, roll)
		assert(#steps >= 2)
		for i, step in ipairs(steps) do
			assert(step.near < 100 and step.at > 2 and step.at < 25)
			assert(i == 1 or step.near > steps[i - 1].near and step.at > steps[i - 1].at)
		end
	end
end

local function money()
	local p = Profiles.make()
	for i = 1, 40 do
		assert(Rules.award(p, "a" .. i, 5) == "ok")
	end
	assert(p.coins == Q.Daily and Rules.today(p, 5) == Q.Daily)
	assert(Rules.award(p, "next", 6) == "ok" and p.coins == Q.Daily + P.First)
	assert(Rules.award(p, "next", 6) == "ok" and p.coins == Q.Daily + P.First)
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

-- What bots draw: never something that was just up, and stories only now and then.
local function questions()
	local rng = 7
	local function roll(n: number): number
		rng = (rng * 16807) % 2147483647
		return rng % n + 1
	end
	local recent, stories = {}, 0
	for _ = 1, 400 do
		local topic = Rules.plaza(recent, roll)
		assert(not table.find(recent, topic))
		stories += if Theme.isStory(topic) then 1 else 0
		table.insert(recent, topic)
		if #recent > 10 then
			table.remove(recent, 1)
		end
	end
	assert(stories > 60 and stories < 150)
end

return function()
	assert(Net.QuizPlaza > 0 and Net.QuizBoard == 0)
	-- Upright phones and tablets: the whole sheet is on screen, at rest and pushed up by the keyboard.
	local View = luau.load(luau.compile(fs.readFile("src/shared/QuizPlaza.luau")), {
		environment = {
			Vector3 = {
				new = function(x: number, y: number, z: number)
					return { X = x, Y = y, Z = z }
				end,
			},
		},
	})() :: any
	for _, aspect in ipairs({ 390 / 844, 360 / 640, 768 / 1024 }) do
		for i = 0, #Place.desks * 2 - 1 do
			local middle = if i % 2 == 0 then 0.3 else 0.38
			local at, look, view = View.upright(aspect, middle, Place.desks[math.floor(i / 2) + 1].x)
			local half = math.tan(math.rad(view / 2))
			local dx, dz = look.X - at.X, look.Z - at.Z
			local far = math.sqrt(dx * dx + dz * dz)
			local pitch = math.atan2(look.Y - at.Y, far)
			local b = Place.board
			for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
				local x, z = Place.out(corner[1] * b.w / 2, b.z)
				local up = b.y + corner[2] * b.h / 2 - at.Y
				local ahead = ((x - at.X) * dx + (z - at.Z) * dz) / far
				local across = ((x - at.X) * dz - (z - at.Z) * dx) / far
				local depth = ahead * math.cos(pitch) + up * math.sin(pitch)
				local high = (up * math.cos(pitch) - ahead * math.sin(pitch)) / depth / half
				assert(math.abs(across) / depth / half / aspect <= 1, "sheet is wider than an upright screen")
				assert(math.abs(high) < 1, "sheet leaves an upright screen")
			end
			assert(view < 118, "too wide a view " .. view .. " " .. aspect)
		end
	end
	geometry()
	likeness()
	money()
	questions()
	local first, second = Place.desks[1], Place.desks[2]
	local function say(world: any, id: number, value: any)
		world.listeners.QuizPlaza(world.online[id], "guess", world.last(id, "question").token, value)
	end
	local function line(packet: any, id: number): any
		for _, item in ipairs(packet.scores) do
			if item.id == id then
				return item
			end
		end
		return nil
	end
	-- Nothing a player gets before the bell may name the title or somebody's words.
	local function sealed(world: any, secret: string)
		for _, item in ipairs(world.sent) do
			if item.packet.phase ~= "result" then
				assert(item.packet.answer == nil and item.packet.topic == nil)
			end
			for _, value in pairs(item.packet) do
				assert(value ~= secret)
			end
		end
	end
	-- Nobody on the floor: no question, and somebody far away hears nothing.
	local quiet = setup(nil)
	quiet.join(1, { X = 0, Y = 3, Z = 68 })
	quiet.run(5)
	assert(#quiet.sent == 0)
	quiet.listeners.QuizPlaza(quiet.online[1], "visit")
	assert(quiet.sat == 1)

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
	local title = Topics[3]
	-- Artist 1 watches. 2 and 4 guess, 9 is somewhere else, and two bots take free desks.
	local mixed = setup(entry())
	mixed.join(2, spot(second.x, second.z))
	mixed.join(4, spot(0, 25))
	Rules.registerLanguage(mixed.online[4], "en")
	mixed.profiles[1] = Profiles.make()
	mixed.profiles[9] = Profiles.make()
	mixed.run(2)
	local kr, us = mixed.last(2), mixed.last(4)
	assert(kr.token == us.token and kr.hint == Answer.hint(title, 0))
	assert(us.length == 9 and us.hint == Answer.hint("Astronaut", 0) and us.answer == nil)
	say(mixed, 4, "ASTRO NAUT")
	assert(mixed.last(4).place == 1)
	for _, code in ipairs({ "pt", "es", "fr", "de", "ja", "th", "id" }) do
		local world = setup(entry())
		world.join(2, spot(second.x, second.z))
		world.join(4, spot(0, 25))
		Rules.registerLanguage(world.online[4], code)
		world.profiles[1] = Profiles.make()
		world.profiles[9] = Profiles.make()
		world.run(2)
		local target = Rules.title(world.online[4], 3)
		assert(world.last(4).hint == Answer.hint(target, 0) and world.last(2).hint == Answer.hint(title, 0))
		say(world, 4, target)
		assert(world.last(4).place == 1)
	end
	local people = setup(entry())
	people.join(1, spot(first.x, first.z))
	people.join(2, spot(second.x, second.z))
	people.join(4, spot(0, 25))
	people.profiles[9] = Profiles.make()
	people.run(2)
	local ask = people.last(2)
	assert(ask.phase == "question" and ask.pixels == "people" and ask.source == "people" and ask.length > 0)
	assert(ask.duration >= P.Seconds and ask.hint ~= title and not ask.mine)
	assert(people.last(1).mine and line(ask, 1) == nil and line(ask, 2) and line(ask, 4))
	assert(line(ask, -1) and line(ask, -2) and not line(ask, -3))
	assert(people.places[1] == 3 and people.places[2] == 4 and people.places[3] == 0)
	-- Wrong, too fast, not a string and from the artist: none of these win.
	say(people, 2, "고양이 아님")
	say(people, 2, title)
	say(people, 4, 5)
	say(people, 1, title)
	assert(people.last(2).phase == "guess" and people.last(2).near < 100 and not people.last(2).place)
	people.run(1)
	local update = people.last(4)
	assert(update.phase == "update" and update.pixels == nil and line(update, 2).near and not line(update, 4).near)
	assert(people.now < update.deadline and update.deadline == ask.deadline)
	-- 4 is first. 2 gets a few more seconds, and a second place without coins.
	say(people, 4, title)
	assert(people.last(4).near == 100 and people.last(4).place == 1)
	people.run(0.5)
	local late = people.last(2)
	assert(late.deadline <= people.now + P.Hurry and late.deadline > people.now + 3 and line(late, 4).place == 1)
	assert(people.profiles[4].coins == 0)
	say(people, 2, title)
	assert(people.last(2).place == 2)
	people.run(2.8)
	local won, lost = people.last(4), people.last(2)
	assert(won.phase == "result" and won.answer == 3 and won.paid == P.First and won.place == 1 and won.pixels == nil)
	assert(lost.phase == "result" and lost.paid == 0 and lost.place == 2 and won.scores[1].id == 4)
	-- One of those who fill a seat got it as well, after the people, and earned points but nothing else.
	assert(line(won, -1).place == 3 and not line(won, -2).place and won.right == 3 and won.round == 1)
	assert(won.duration == P.Result and line(won, 4).gain == P.Points[1] and line(won, 4).total == P.Points[1])
	assert(line(won, 2).gain == P.Points[2] and line(won, -1).gain == P.Points[3] and line(won, 1) == nil)
	-- Reactions: a known face, from somebody who plays, not too often, and to everybody around.
	people.listeners.QuizPlaza(people.online[2], "react", 2)
	people.listeners.QuizPlaza(people.online[2], "react", 1)
	people.listeners.QuizPlaza(people.online[4], "react", 9)
	people.listeners.QuizPlaza(people.online[4], "react", "안녕")
	people.listeners.QuizPlaza(people.online[1], "react", 1)
	assert(#people.faces == 3 and people.faces[1].packet.id == 2 and people.faces[1].packet.face == 2)
	assert(people.profiles[4].coins == P.First and people.profiles[2].coins == 0 and people.profiles[1].coins == 0)
	sealed(people, "고양이 아님")
	-- Recommendations: not from the artist, not for an old question, once each.
	people.listeners.QuizPlaza(people.online[1], "like", won.token)
	people.listeners.QuizPlaza(people.online[2], "like", "stale")
	people.listeners.QuizPlaza(people.online[2], "like", won.token)
	people.listeners.QuizPlaza(people.online[2], "like", won.token)
	people.run(P.Result)
	assert(people.likes == 1)
	assert(people.profiles[1].coins == P.Like and people.profiles[9].coins == P.Like)
	-- A report clears the board for everybody and pays nobody, not even who was right.
	local again = people.last(2, "question")
	assert(again.token ~= won.token)
	say(people, 4, title)
	people.listeners.QuizPlaza(people.online[2], "report", again.token)
	people.run(1)
	assert(people.flags == 1 and people.last(1).phase == "pulled" and people.last(2).phase == "pulled")
	assert(people.profiles[4].coins == P.First and people.profiles[1].coins == P.Like)

	-- Alone against three bots: they come close, nobody but a person can win, and being right ends it at once.
	local alone = setup(entry())
	alone.profiles[9] = Profiles.make()
	alone.join(1, spot(first.x, first.z))
	alone.run(1)
	local solo = alone.last(1)
	assert(solo.source == "bot" and not solo.mine and #solo.scores == 4 and solo.duration == Q.StorySeconds)
	alone.run(solo.duration + 1)
	local over = alone.last(1)
	assert(over.phase == "result" and over.duration == P.Missed and over.paid == 0 and Theme.isStory(over.answer))
	for _, item in ipairs(over.scores) do
		assert(not item.place and (item.id == 1 or item.near and item.near < 100))
	end
	alone.run(P.Missed + 0.5)
	local next = alone.last(1, "question")
	assert(next.token ~= solo.token)
	-- Two clues open up on the way.
	alone.run(next.duration * 0.75)
	assert(alone.last(1).stage == 2 and alone.last(1).hint ~= next.hint)
	-- A sentence with one word slightly off counts.
	local sentence = nil
	for id = Theme.firstStory, #Topics do
		if Theme.isStory(id) and Answer.hint(Topics[id], 0) == next.hint then
			sentence = Topics[id]
		end
	end
	assert(sentence)
	say(alone, 1, (string.gsub(sentence, "가 ", " ", 1)))
	assert(alone.last(1).place == 1)
	alone.run(2.8)
	assert(alone.last(1).phase == "result" and alone.profiles[1].coins == P.First)
	-- Everybody walks off: the board rests and nobody is paid.
	alone.online[1].busy = true
	alone.run(Q.StorySeconds * 2)
	assert(alone.last(1).phase == "idle" and alone.profiles[1].coins == P.First)

	-- A block in either direction covers the picture for somebody who walks up later, and their guesses do not count.
	for _, way in ipairs({ { 9, 3 }, { 3, 9 } }) do
		local world = setup(entry())
		world.profiles[9] = Profiles.make()
		world.profiles[1] = Profiles.make()
		world.profiles[3] = Profiles.make()
		world.join(2, spot(first.x, first.z))
		world.run(2)
		world.profiles[way[1]].blocked[tostring(way[2])] = true
		world.join(3, spot(second.x, second.z))
		world.run(2)
		local covered = world.last(3, "question")
		assert(covered.hidden and covered.pixels == nil)
		say(world, 3, title)
		world.run(covered.duration + 1)
		assert(world.profiles[3].coins == 0 and world.last(3).phase == "result" and not world.last(3).place)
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
