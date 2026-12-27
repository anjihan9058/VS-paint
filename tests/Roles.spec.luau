--!strict
local Role = require("../src/server/RoleRules")

return function()
	assert(not Role.isAdmin(10, 0, {}, false, false))
	assert(not Role.isAdmin(-1, 0, {}, false, false))
	assert(Role.isAdmin(-1, 0, {}, true, false))
	assert(not Role.isAdmin(-2, 0, {}, true, false))
	assert(Role.isAdmin(10, 10, {}, false, false))
	assert(Role.isAdmin(10, 11, { [10] = true }, false, false))
	assert(not Role.isAdmin(10, 11, { [10] = false }, true, false))
end
