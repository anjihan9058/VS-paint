--!strict
local Role = {}

function Role.isAdmin(
	id: number,
	ownerId: number,
	allowed: { [number]: boolean },
	testAdmin: boolean,
	unpublished: boolean
): boolean
	local tester = testAdmin and (id == -1 or (unpublished and id > 0))
	return tester or (id > 0 and (id == ownerId or allowed[id] == true))
end

return table.freeze(Role)
