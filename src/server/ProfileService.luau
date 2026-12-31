--!strict
local Store = require(script.Parent.Storage)
local Rules = require(script.Parent.ProfileRules)
local Profile = {}
local loaded: { [number]: any } = {}
local active: { [number]: boolean } = {}
local failure = "저장소에 연결할 수 없어요. 잠시 후 다시 시도해 주세요."

local function key(id: number): string
	return "u/" .. tostring(id)
end

local function accept(id: number, data: any)
	if active[id] and (not loaded[id] or data.revision >= loaded[id].revision) then
		loaded[id] = data
	end
end

function Profile.load(id: number): boolean
	active[id] = true
	local ok, data = Store.read(key(id))
	if not ok then
		return false
	end
	if data == nil then
		data = Rules.make()
	end
	if not Rules.valid(data) then
		return false
	end
	Rules.upgrade(data)
	accept(id, data)
	return true
end

function Profile.get(id: number): any
	return loaded[id]
end

-- Update the latest persisted version, never a join-time snapshot. A failed read cannot erase player data.
-- The third result is the saved profile, also for players on another server.
function Profile.update(id: number, change: (any) -> string): (boolean, string, any)
	local result = failure
	local ok, saved = Store.update(key(id), function(current)
		local profile = if current == nil then Rules.make() else current
		if not Rules.valid(profile) then
			result = "프로필 버전을 확인할 수 없어요."
			return nil
		end
		Rules.upgrade(profile)
		result = change(profile)
		if result ~= "ok" then
			return nil
		end
		profile.revision += 1
		return profile
	end, { id })
	if not ok then
		return false, failure
	end
	if not saved then
		return false, result
	end
	accept(id, saved)
	return true, "ok", saved
end

-- The second result is false when this receipt had been paid out before.
function Profile.credit(id: number, purchase: string, coins: number, robux: number?): (boolean, boolean)
	local fresh = false
	local ok = Profile.update(id, function(p)
		fresh = Rules.credit(p, purchase, coins, robux, os.time())
		return "ok"
	end)
	return ok, fresh
end

function Profile.forget(id: number)
	active[id] = nil
	loaded[id] = nil
end

function Profile.compatible(a: number, b: number): boolean
	local left, right = loaded[a], loaded[b]
	return left ~= nil and right ~= nil and not left.blocked[tostring(b)] and not right.blocked[tostring(a)]
end

return Profile
