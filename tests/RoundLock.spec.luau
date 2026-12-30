--!strict
local Lock = require("../src/server/RoundLock")

return function()
	local first: any = { Anchored = false }
	local second: any = { Anchored = false }
	local other: any = { Anchored = true }
	Lock.acquire(1, first)
	Lock.acquire(1, first)
	Lock.acquire(2, other)
	assert(first.Anchored)
	Lock.acquire(1, second)
	assert(not first.Anchored and second.Anchored)
	Lock.release(1)
	Lock.release(1)
	Lock.release(2)
	assert(not second.Anchored and other.Anchored)
	for _ = 1, 10 do
		Lock.acquire(1, second)
		assert(second.Anchored)
		Lock.release(1)
		assert(not second.Anchored)
	end
end
