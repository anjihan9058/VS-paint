--!strict
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.ServerConfig)
local Storage = {}

local studio = RunService:IsStudio()
local memory = studio and not Config.StudioDataStore
local db: any = nil
local cache: { [string]: any } = {}
local boards: { [string]: { [number]: number } } = {}
local pending = 0
local closing = false

if not memory then
	db = DataStoreService:GetDataStore(if studio then "HalfDraw_Studio_v1" else "HalfDraw_v1")
end

local function clone(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local output: any = {}
	for k, v in pairs(value) do
		output[k] = clone(v)
	end
	return output
end

local function attempt(callback: () -> any): (boolean, any)
	pending += 1
	for i = 1, 3 do
		local ok, result = pcall(callback)
		if ok then
			pending -= 1
			return true, result
		end
		if i < 3 then
			task.wait(0.5 * 2 ^ (i - 1) + math.random() * 0.2)
		end
	end
	pending -= 1
	warn("[HalfDraw] Storage request failed after three attempts")
	return false, nil
end

function Storage.read(key: string): (boolean, any)
	return attempt(function()
		if memory then
			return clone(cache[key])
		end
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false
		local value = db:GetAsync(key, options)
		return value
	end)
end

-- Transforms can run more than once. No UI, yielding or external side effects inside a transform.
function Storage.update(key: string, transform: (any) -> any, userIds: { number }?): (boolean, any)
	return attempt(function()
		if memory then
			local updated = transform(clone(cache[key]))
			if updated ~= nil then
				cache[key] = clone(updated)
			end
			return updated
		end
		local result = db:UpdateAsync(key, function(old: any)
			local updated = transform(old)
			if updated == nil then
				return nil
			end
			return updated, userIds or {}
		end)
		return result
	end)
end

function Storage.remove(key: string): boolean
	local ok = attempt(function()
		if memory then
			cache[key] = nil
		else
			db:RemoveAsync(key)
		end
		return true
	end)
	return ok
end

-- One page per call, retaining the cursor object on this server only.
function Storage.scan(prefix: string, pages: any): (boolean, any)
	return attempt(function()
		local names = {}
		if memory then
			for k in pairs(cache) do
				if string.sub(k, 1, #prefix) == prefix then
					table.insert(names, k)
				end
			end
			return { names = names }
		end
		if pages then
			pages:AdvanceToNextPageAsync()
		else
			pages = db:ListKeysAsync(prefix, 12, "", true)
		end
		for _, item in ipairs(pages:GetCurrentPage()) do
			table.insert(names, item.KeyName)
		end
		return { names = names, nextPage = if pages.IsFinished then nil else pages }
	end)
end

-- Ordered boards hold one whole number per user. Profiles stay the source of truth.
local function ordered(board: string): OrderedDataStore
	return DataStoreService:GetOrderedDataStore(if studio then "HalfDraw_Board_Studio" else "HalfDraw_Board", board)
end

function Storage.rank(board: string, id: number, value: number): boolean
	local ok = attempt(function()
		if memory then
			boards[board] = boards[board] or {}
			boards[board][id] = math.max(boards[board][id] or 0, value)
		else
			-- Concurrent settlements may finish out of order. Each scope is cumulative.
			ordered(board):UpdateAsync(tostring(id), function(old)
				return math.max(old or 0, value)
			end)
		end
		return true
	end)
	return ok
end

-- Highest first: { { id, value } }.
function Storage.top(board: string, count: number): (boolean, any)
	return attempt(function()
		local rows = {}
		if memory then
			for id, value in pairs(boards[board] or {}) do
				table.insert(rows, { id = id, value = value })
			end
			table.sort(rows, function(a, b)
				return a.value > b.value
			end)
			while #rows > count do
				table.remove(rows)
			end
			return rows
		end
		for _, entry in ipairs(ordered(board):GetSortedAsync(false, count):GetCurrentPage()) do
			local id = tonumber(entry.key)
			if id and entry.value > 0 then
				table.insert(rows, { id = id, value = entry.value })
			end
		end
		return rows
	end)
end

function Storage.isMemory(): boolean
	return memory
end

game:BindToClose(function()
	closing = true
	local untilTime = os.clock() + 24
	while pending > 0 and os.clock() < untilTime do
		task.wait(0.1)
	end
end)

function Storage.closing(): boolean
	return closing
end

return Storage
