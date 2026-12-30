--!strict
-- Runs the real PlayService with stand-ins for Roblox: who waits, when a round starts and who earns something.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Config = require("../src/shared/Config")
local Match = require("../src/server/MatchService")
local Queue = require("../src/server/QueueService")

local function setup(newcomers: { [number]: boolean }, blocked: ((number, number) -> boolean)?): any
	local world: any = { now = 100, sent = {}, rewards = {}, listeners = {}, online = {}, stepped = {} }
	local heartbeat: () -> ()
	local service: any = {}
	function service:GetPlayers()
		local list = {}
		for _, p in pairs(world.online) do
			table.insert(list, p)
		end
		return list
	end
	function service:GetPlayerByUserId(id: number)
		return world.online[id]
	end
	local serial = 0
	local services: { [string]: any } = {
		Players = service,
		HttpService = {
			GenerateGUID = function()
				serial += 1
				return "round" .. serial
			end,
		},
		RunService = {
			Heartbeat = {
				Connect = function(_, fn)
					heartbeat = fn
				end,
			},
		},
		ReplicatedStorage = {
			WaitForChild = function()
				return setmetatable({}, {
					__index = function(_, key)
						return "../src/shared/" .. key
					end,
				})
			end,
		},
	}
	local modules: { [string]: any } = {
		QueueService = Queue,
		MatchService = Match,
		CanvasService = require("../src/server/CanvasService"),
		HonorRules = require("../src/server/HonorRules"),
		Analytics = function() end,
		RoundLock = { acquire = function() end, release = function() end },
		Plaza = {
			setCounts = function() end,
			stepOut = function(player, place)
				world.stepped[player.UserId] = place
			end,
			build = function(join)
				world.portal = join
			end,
		},
		Network = {
			send = function(player, event, ...)
				table.insert(world.sent, { id = player.UserId, event = event, args = { ... } })
			end,
			notice = function() end,
			listen = function(event, fn)
				world.listeners[event] = fn
			end,
		},
		["../src/shared/Config"] = Config,
		["../src/shared/CanvasMath"] = require("../src/shared/CanvasMath"),
		["../src/shared/Challenge"] = require("../src/shared/Challenge"),
		["../src/shared/ArtworkCodec"] = require("../src/shared/ArtworkCodec"),
		["../src/shared/Topics"] = require("../src/shared/Topics"),
		["../src/shared/BotArtist"] = require("../src/shared/BotArtist"),
	}
	local Play = luau.load(fs.readFile("src/server/PlayService.luau"), {
		debugName = "PlayService",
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
			script = {
				Parent = setmetatable({}, {
					__index = function(_, key)
						return key
					end,
				}),
			},
			Random = {
				new = function()
					return {
						NextInteger = function(_, _low, high)
							return high
						end,
						NextNumber = function()
							return 0.5
						end,
					}
				end,
			},
			task = {
				spawn = function(fn, ...)
					fn(...)
				end,
				defer = function(fn, ...)
					fn(...)
				end,
			},
			require = function(key)
				return assert(modules[key], key)
			end,
		},
	})()
	Play.start({
		canPlay = function()
			return true
		end,
		compatible = blocked or function()
			return true
		end,
		refresh = function() end,
		profile = function() end,
		rights = function()
			return { fine = false, paint = false }
		end,
		first = function(player)
			return newcomers[player.UserId] == true
		end,
		began = function(player)
			newcomers[player.UserId] = nil
		end,
		reward = function(player)
			table.insert(world.rewards, player.UserId)
		end,
		honor = function() end,
	})
	function world.enter(id: number): any
		local player = { UserId = id, DisplayName = "P" .. id, Parent = service }
		world.online[id] = player
		return player
	end
	function world.tick(seconds: number)
		world.now += seconds
		heartbeat()
	end
	-- The latest packet of one kind that a player received.
	function world.last(id: number, event: string): any
		for i = #world.sent, 1, -1 do
			local packet = world.sent[i]
			if packet.id == id and packet.event == event then
				return packet.args[1]
			end
		end
		return nil
	end
	-- Everyone draws enough to count, then the round runs to its result.
	function world.finish(ids: { number })
		world.tick(Config.Prepare)
		local key = world.last(ids[1], "MatchState").id
		for batch = 1, 20 do
			world.now += 0.2
			for _, id in ipairs(ids) do
				local at = (batch - 1) * 128
				world.listeners.StrokeBatch(world.online[id], key, batch, {
					{ kind = "start", points = { at, at + 62 }, tool = "pen", size = 2, color = 5 },
					{ kind = "finish" },
				})
			end
		end
		world.tick(60)
		world.tick(1)
	end
	world.play = Play
	return world
end

return function()
	-- A newcomer waits a few seconds and then plays with a bot. That stays practice.
	local w = setup({ [1] = true })
	local one = w.enter(1)
	w.portal(one, 2)
	local waiting = w.last(1, "MatchState")
	assert(waiting.state == "Queued" and waiting.first and waiting.due == 100 + Config.FirstWait)
	assert(Config.FirstWait >= 3 and Config.FirstWait <= 5)
	w.tick(Config.FirstWait - 0.1)
	assert(w.last(1, "MatchState").state == "Queued")
	w.tick(0.1)
	local packet = w.last(1, "MatchState")
	assert(packet.state == "Preparing" and packet.bots and packet.mode == 2 and packet.filled == nil)
	w.finish({ 1 })
	local result = w.last(1, "RevealResult")
	assert(result.bots and result.labels[3 - packet.region] ~= "빈 자리" and #w.rewards == 0)

	-- Playing again waits for people again, now for the longer time.
	w.listeners.ExitMatch(one, result.id, true)
	waiting = w.last(1, "MatchState")
	assert(waiting.state == "Queued" and not waiting.first and waiting.due == w.now + Config.FillWait)
	-- Somebody arrives in time, so no bot joins.
	w.tick(5)
	w.portal(w.enter(2), 2)
	packet = w.last(1, "MatchState")
	assert(packet.state == "Preparing" and not packet.bots and packet.filled == nil)
	assert(w.last(2, "MatchState").id == packet.id)
	-- Nobody in a round sends or receives chat. People in the lobby do.
	w.enter(8)
	w.enter(9)
	assert(not w.play.canChat(1, 2) and not w.play.canChat(8, 1) and not w.play.canChat(1, 8))
	assert(w.play.canChat(8, 9) and w.play.canChat(8, 8))

	-- Three people in a queue for four leave together when the first wait ends. One bot fills up.
	w = setup({})
	for id = 1, 3 do
		w.portal(w.enter(id), 4)
		w.tick(2)
	end
	w.tick(Config.FillWait - 6.1)
	assert(w.last(3, "MatchState").state == "Queued")
	w.tick(0.2)
	packet = w.last(1, "MatchState")
	assert(packet.state == "Preparing" and not packet.bots and #packet.filled == 1 and packet.remaining == 3)
	assert(w.last(2, "MatchState").id == packet.id and w.last(3, "MatchState").id == packet.id)
	-- Everyone steps out of the ring to a place of their own.
	assert(w.stepped[1] == 1 and w.stepped[2] == 2 and w.stepped[3] == 3)
	w.finish({ 1, 2, 3 })
	result = w.last(1, "RevealResult")
	local seat = packet.filled[1]
	assert(not result.bots and result.participants[seat] == 0 and result.labels[seat] ~= "빈 자리")
	assert(not result.eligible[seat] and not result.team)
	-- People keep the rules of a round between people: coins and recommendations, never for the bot.
	table.sort(w.rewards)
	assert(#w.rewards == 3 and w.rewards[1] == 1 and w.rewards[3] == 3)
	w.listeners.Recommend(w.online[1], result.id, seat)
	assert(w.last(1, "Votes") == nil)
	w.listeners.Recommend(w.online[1], result.id, w.last(2, "MatchState").region)
	assert(w.last(1, "Votes") == result.id)

	-- Blocked people never meet, also not when the wait ends. Cancelling stops the clock.
	w = setup({}, function()
		return false
	end)
	w.portal(w.enter(1), 2)
	w.portal(w.enter(2), 2)
	w.portal(w.enter(3), 4)
	w.listeners.QueueLeave(w.online[3])
	w.tick(Config.FillWait)
	w.tick(0)
	local a, b = w.last(1, "MatchState"), w.last(2, "MatchState")
	assert(a.bots and b.bots and a.id ~= b.id)
	assert(w.last(3, "MatchState").state == "Lobby" and w.play.inLobby(w.online[3]))
end
