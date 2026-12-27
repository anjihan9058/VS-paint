--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Contracts = require(ReplicatedStorage.HalfDraw.NetContracts)
local Network = {}
local events: { [string]: RemoteEvent } = {}
local buckets: { [Player]: { [string]: { tokens: number, time: number } } } = {}
local folder = Instance.new("Folder")
folder.Name = "HalfDrawEvents"

for name in pairs(Contracts) do
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	events[name] = event
end

local function take(player: Player, key: string, rate: number): boolean
	local now = os.clock()
	local map = buckets[player] or {}
	buckets[player] = map
	local capacity = math.max(2, rate * 1.5)
	local bucket = map[key] or { tokens = capacity, time = now }
	map[key] = bucket
	bucket.tokens = math.min(capacity, bucket.tokens + (now - bucket.time) * rate)
	bucket.time = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function Network.listen(key: string, handler: (Player, ...any) -> ())
	local rate = (Contracts :: any)[key]
	assert(rate > 0)
	events[key].OnServerEvent:Connect(function(player, ...)
		if player.Parent ~= Players or select("#", ...) > 6 or not take(player, key, rate) then
			return
		end
		handler(player, ...)
	end)
end

function Network.send(player: Player?, name: string, ...: any)
	if player and player.Parent == Players then
		events[name]:FireClient(player, ...)
	end
end

function Network.notice(player: Player?, message: string, code: string?)
	Network.send(player, "Notice", message, code)
end

function Network.open()
	folder.Parent = ReplicatedStorage
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return Network
