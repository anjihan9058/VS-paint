--!strict
-- Runs the real hall service with stand-ins for Roblox: what hangs, who may see it, what a vote and a report do.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Config = require("../src/shared/Config")
local Layout = require("../src/shared/ExhibitLayout")
local Place = require("../src/shared/QuizPlaza")
local Net = require("../src/shared/NetContracts")
local Rules = require("../src/server/QuizRules")
local Catalog = require("../src/server/QuizCatalog")
local Profiles = require("../src/server/ProfileRules")
local E, P = Config.Exhibit, Config.QuizPlaza
local month = 30 * 86400

local function row(id: string, owners: { number }, likes: number?, week: number?, weekLikes: number?): any
	return {
		id = id,
		topic = 3,
		owners = owners,
		grants = {},
		named = { owners[1] },
		ticket = "t" .. id,
		at = 10,
		status = "approved",
		full = true,
		likes = likes,
		week = week,
		weekLikes = weekLikes,
	}
end

local function setup(rows: { any }, week: number): any
	local world: any = { now = 1000, sent = {}, online = {}, profiles = {}, loads = 0, notices = {}, readable = true }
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
			for _, item in ipairs(threads) do
				if item.at <= world.now then
					local ok, wait = coroutine.resume(item.thread)
					assert(ok, tostring(wait))
					item.at = world.now + wait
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
	function players:GetNameFromUserIdAsync(id: number)
		return "name" .. id
	end
	local services: { [string]: any } = {
		Players = players,
		ReplicatedStorage = {
			WaitForChild = function()
				return { Config = "Config" }
			end,
		},
	}
	local modules: { [string]: any } = {
		Config = Config,
		QuizRules = Rules,
		Network = {
			listen = function(name, fn)
				assert(name == "Exhibit")
				world.act = fn
			end,
			send = function(p, name, a, b)
				table.insert(world.sent, { id = p.UserId, name = name, a = a, b = b })
			end,
			notice = function(p, text)
				table.insert(world.notices, { id = p.UserId, text = text })
			end,
		},
		ProfileService = {
			get = function(id)
				return if world.online[id] then world.profiles[id] else nil
			end,
			update = function(id, change)
				local result = change(world.profiles[id])
				if result == "ok" then
					world.profiles[id].revision += 1
				end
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
			ranked = function()
				if not world.readable then
					return nil, {}
				end
				return Catalog.ranked(rows), Catalog.ranked(rows, week)
			end,
			exhibit = function(entry)
				world.loads += 1
				if entry.gone then
					return nil
				end
				return {
					pixels = "raw",
					encoded = "art-" .. entry.id,
					mode = 2,
					topic = entry.topic,
					source = "people",
					profiles = world.profiles,
				}
			end,
			cheer = function(votes)
				for _, vote in ipairs(votes) do
					Catalog.cheer(vote.row, vote.count, week)
				end
				return true
			end,
			flag = function(entry)
				entry.status = "flagged"
				return true
			end,
		},
	}
	local parent = setmetatable({}, {
		__index = function(_, name)
			return name
		end,
	})
	local service: any = luau.load(fs.readFile("src/server/ExhibitService.luau"), {
		debugName = "ExhibitService",
		environment = {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
				BindToClose = function() end,
			},
			script = { Parent = parent },
			require = function(name)
				return assert(modules[name], name)
			end,
			task = {
				spawn = spawn,
				wait = function(n)
					coroutine.yield(n or 0)
				end,
			},
			os = {
				time = function()
					return math.floor(world.now)
				end,
			},
			warn = function(...)
				error(table.concat({ tostring((select(1, ...))), tostring((select(2, ...))) }, " "))
			end,
			math = math,
			table = table,
			pairs = pairs,
			ipairs = ipairs,
			pcall = pcall,
			type = type,
		},
	})()
	function world.join(id: number): any
		local p = { UserId = id, DisplayName = "Player" .. id }
		world.profiles[id] = world.profiles[id] or Profiles.make()
		world.online[id] = p
		return p
	end
	function world.state(id: number): any
		for i = #world.sent, 1, -1 do
			if world.sent[i].id == id and world.sent[i].name == "ExhibitState" then
				return world.sent[i].a
			end
		end
		return nil
	end
	function world.art(id: number): { [string]: number }
		local got = {}
		for _, item in ipairs(world.sent) do
			if item.id == id and item.name == "ExhibitArt" then
				assert(item.b == "art-" .. item.a)
				got[item.a] = (got[item.a] or 0) + 1
			end
		end
		return got
	end
	world.start = service.start
	return world
end

local function geometry()
	local r = Layout.ring
	-- Clear of the quiz, the lobby floor and the portals.
	assert(Layout.ringDistance(Place.x, Place.z) > r.radius + Place.radius)
	assert(Layout.ringDistance(0, 28) > r.radius + 93 - 0.1)
	assert(Layout.ringDistance(58, -6) > r.radius + 20 and Layout.ringDistance(117, -6) > r.radius + 16)
	local seen = {}
	local step = (360 - r.open * 2) / r.panels
	for i = 1, r.panels do
		local angle = Layout.panelAngle(i)
		assert(angle > r.open + step / 2 - 0.01 and angle < 360 - r.open - step / 2 + 0.01)
		for _, other in ipairs(seen) do
			assert(math.abs(angle - other) > step - 0.01)
		end
		table.insert(seen, angle)
	end
	-- The newest one is straight ahead, and a full collection fits.
	assert(Layout.panelAngle(1) == 180 and r.panels * Layout.rows(Config.MaxSaved) >= Config.MaxSaved)
	assert(Layout.rows(0) == 1 and Layout.rows(r.panels) == 1 and Layout.rows(r.panels + 1) == 2)
	assert(Layout.inHall(0, Layout.upper + 3, -90) and not Layout.inHall(0, 3, -90) and not Layout.inHall(0, 9, -60))
	-- The winners stand on the lobby floor, clear of the arrival mat, both portals and the steps of the hall.
	local p = Layout.podium
	assert(p.z + p.radius < 68 - 40 and p.z - p.radius > -46 + 12 and p.radius < 64 - 30)
	-- There is room to walk around the middle of the hall and past the stairs on both floors.
	local h = Layout.hall
	assert(h.stage.radius < h.well and h.stage.z - h.stage.radius > h.rim and h.stage.z + h.stage.radius < h.front)
	assert(h.stairs - h.well > 12 and h.wall - h.stairs > 6 and h.head - h.back > 12 and h.rim - h.back > 12)
	assert(h.front - h.foot > 6 and math.deg(math.atan2(Layout.upper - Layout.ground, h.foot - h.head)) < 32)
	assert(Layout.inHall(h.wall - 1, Layout.upper + 3, h.back + 2) and not Layout.inHall(h.wall + 4, 12, -90))
	for _, screen in ipairs({ { 320, 540 }, { 390, 785 }, { 568, 236 }, { 750, 323 }, { 820, 1122 }, { 1920, 1000 } }) do
		for _, wide in ipairs({ true, false }) do
			local view = Layout.viewer(screen[1], screen[2], wide)
			local art, info = view.art, view.info
			assert(
				art.x >= 8 and art.y >= 8 and art.w >= 160 and math.abs(art.w - art.h * (if wide then 2 else 1)) <= 1
			)
			assert(art.x + art.w + 8 <= screen[1] and art.y + art.h + 8 <= screen[2])
			assert(info.x >= 0 and info.y >= 0 and info.w >= 200 and info.h >= 208)
			assert(info.x + info.w <= screen[1] and info.y + info.h <= screen[2])
			assert(if view.flat then art.x + art.w + 8 <= info.x else art.y + art.h + 8 <= info.y)
		end
	end
end

local function ranking()
	local rows = { row("a", { 1 }, 4), row("b", { 1 }, 9), row("c", { 1 }), row("d", { 1 }, 4), row("e", { 1 }, 20) }
	rows[4].at = 5
	rows[5].status = "flagged"
	local best = Catalog.ranked(rows)
	assert(#best == 3 and best[1].id == "b" and best[2].id == "d" and best[3].id == "a")
	Catalog.cheer(rows[1], 2, 7)
	Catalog.cheer(rows[1], 1, 7)
	assert(rows[1].likes == 7 and rows[1].weekLikes == 3 and Catalog.ranked(rows, 7)[1].id == "a")
	Catalog.cheer(rows[1], 1, 8)
	assert(rows[1].likes == 8 and rows[1].weekLikes == 1 and #Catalog.ranked(rows, 7) == 0)
	-- After thirty days only recommended drawings stay, plus reported ones that wait for a review.
	rows[5].flaggedAt = month
	Catalog.compact(rows, month + 20)
	assert(#rows == 4 and not Catalog.find(rows, "c") and Catalog.find(rows, "e"))
	Catalog.compact(rows, month * 2 + 20)
	assert(#rows == 3 and not Catalog.find(rows, "e"))
	local many = {}
	for i = 1, E.Keep + 5 do
		table.insert(many, row(string.format("%02d", i), { 1 }, i))
	end
	Catalog.compact(many, month + 20)
	assert(#many == E.Keep and E.Keep >= E.Best and not Catalog.find(many, "05"))
	-- A full list makes room by dropping the oldest ordinary drawing, not one the hall may be showing.
	local full = { row("loved", { 1 }, 3) }
	full[1].at = 1
	for i = 2, 256 do
		table.insert(full, row("f" .. i, { 1 }))
	end
	local fresh = row("new", { 1 })
	fresh.at = 10 + 86400
	fresh.grants = { "g" }
	assert(Catalog.queue(full, fresh) and #full == 256)
	assert(Catalog.find(full, "loved") and not Catalog.find(full, "f2") and Catalog.find(full, "new"))
	-- Declined and held rows keep neither artists nor theme, and never rank.
	assert(#Catalog.ranked({ { id = "x", at = 1, status = "declined", likes = 9 } }) == 0)
	-- They no longer come up as questions, but can still hang and be reviewed.
	local viewer = Profiles.make()
	assert(
		not Catalog.available(many[1], 2, viewer, month + 20)
			and Catalog.available(many[1], 2, viewer, month + 20, true)
	)
end

local function credits()
	local a, b = Profiles.make(), Profiles.make()
	local function art(credit: boolean?): any
		return {
			id = "x",
			participants = { 1, 2 },
			topicId = 3,
			mode = 2,
			pixels = "p",
			created = 1,
			quizConsent = "yes",
			quizCredit = credit,
		}
	end
	Profiles.save(a, art(true))
	Profiles.save(b, art(nil))
	local all = { [1] = a, [2] = b }
	local entry = Catalog.entry(art(true), all, "t", 10)
	assert(#entry.named == 1 and entry.named[1] == 1)
	local rows = { entry }
	b.works[1].quizCredit = true
	assert(Catalog.queue(rows, Catalog.entry(art(true), all, "t", 10)) and #rows == 1 and #rows[1].named == 2)
	-- Recommendations alone pay nothing for being shown.
	local artist = Profiles.make()
	assert(Rules.royalty(artist, "hall/x/7", { 7 }, 5) == "ok" and artist.coins == P.Like)
	assert(Rules.royalty(artist, "hall/x/7", { 7 }, 5) == "ok" and artist.coins == P.Like)
end

return function()
	assert(Net.Exhibit > 0 and Net.ExhibitState == 0 and Net.ExhibitArt == 0)
	geometry()
	ranking()
	credits()
	local rows = {}
	for i = 1, E.Best + 2 do
		table.insert(rows, row("w" .. i, { 1, 9 }, 50 - i))
	end
	rows[2].gone = true
	Catalog.cheer(rows[5], 1, 4)
	local world = setup(rows, 4)
	world.profiles[9] = Profiles.make()
	local artist, guest = world.join(1), world.join(2)
	local busy = world.join(3)
	busy.busy = true
	world.start()
	world.run(E.Best + 3)
	local seen = world.state(2)
	assert(#seen.best == E.Best and #seen.week == 1 and seen.week[1].id == "w5" and seen.week[1].likes == 1)
	-- One that lost its consent makes room for the next.
	assert(seen.best[1].id == "w1" and seen.best[2].id == "w3" and seen.best[E.Best].id == "w" .. E.Best + 1)
	assert(seen.best[1].names[1] == "Player1" and #seen.best[1].names == 1)
	assert(not seen.best[1].mine and world.state(1).best[1].mine)
	-- Every picture travels once, and nobody in a round is disturbed.
	local got = world.art(2)
	for _, item in ipairs(seen.best) do
		assert(got[item.id] == 1)
	end
	assert(got.w5 == 1 and world.state(3) == nil)
	busy.busy = false
	world.run(1)
	assert(world.state(3))
	local loads = world.loads
	world.run(E.Refresh * 2)
	assert(world.loads <= loads + 2 and world.art(2).w1 == 1)
	-- A vote counts once and pays both artists. Artists cannot vote for themselves.
	world.act(artist, "like", "w1")
	world.act(guest, "like", "nothing")
	world.act(guest, "like", "w1")
	world.act(guest, "like", "w1")
	world.run(E.Refresh + 12)
	assert(rows[1].likes == 50 and world.state(2).best[1].likes == 50 and world.state(2).best[1].liked)
	assert(world.profiles[1].coins == P.Like and world.profiles[9].coins == P.Like and world.profiles[2].coins == 0)
	-- A block hides the picture from that player only. Without it the picture is sent again.
	world.profiles[2].blocked["1"] = true
	world.profiles[2].revision += 1
	world.run(1)
	assert(world.state(2).best[1].hidden and world.state(2).best[1].id == nil and not world.state(3).best[1].hidden)
	world.act(guest, "report", "w1")
	assert(rows[1].status == "approved")
	world.profiles[2].blocked["1"] = nil
	world.profiles[2].revision += 1
	world.run(8)
	assert(world.state(2).best[1].id == "w1" and world.art(2).w1 == 2)
	-- When the shared list cannot be read, the walls stay as they are.
	world.readable = false
	world.run(E.Refresh + 2)
	assert(#world.state(2).best == E.Best)
	world.readable = true
	-- A report takes it down for everybody at once.
	world.act(guest, "report", "w1")
	world.run(1)
	assert(rows[1].status == "flagged" and world.state(3).best[1].id == "w3")
	for _, item in ipairs(world.state(1).best) do
		assert(item.id ~= "w1")
	end
	-- One player cannot clear the hall.
	for i = 3, E.Best + 2 do
		world.act(guest, "report", "w" .. i)
	end
	local down = 0
	for _, item in ipairs(rows) do
		down += if item.status == "flagged" then 1 else 0
	end
	assert(down == E.Reports)
	world.run(1)
	assert(world.state(2).best[1] and world.state(2).best[1].hidden)
end
