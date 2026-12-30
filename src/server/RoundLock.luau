--!strict
-- Hold a strong reference for the lifetime of the round. A weak Instance key can
-- disappear during GC even while the part is still in the character hierarchy.
local RoundLock = {}
local held: { [number]: BasePart } = {}

function RoundLock.release(id: number)
	local root = held[id]
	held[id] = nil
	if root then
		root.Anchored = false
	end
end

function RoundLock.acquire(id: number, root: BasePart)
	if held[id] == root then
		return
	end
	RoundLock.release(id)
	-- Only release anchors placed by this service.
	if not root.Anchored then
		held[id] = root
		root.Anchored = true
	end
end

return table.freeze(RoundLock)
