--!strict
local Flags = require("../src/shared/Flags")
local Rules = require("../src/server/ProfileRules")

return function()
	assert(Flags.emoji("KR") == utf8.char(0x1F1F0, 0x1F1F7), "Korea")
	assert(Flags.emoji("BR") == utf8.char(0x1F1E7, 0x1F1F7), "Brazil")
	for _, bad in ipairs({ "XX", "", "kr", "K", "KOR", "ZZ" }) do
		assert(Flags.emoji(bad) == nil, "no flag for " .. bad)
	end
	assert(Flags.emoji(nil) == nil and Flags.emoji(82) == nil, "missing value")
	local seen = {}
	for _, country in ipairs(Flags.countries) do
		assert(#country.code == 2 and not seen[country.code] and country.name ~= "", country.code)
		seen[country.code] = true
	end

	local p = Rules.make()
	assert(p.flag == nil and Rules.valid(p), "Nobody starts with a flag")
	assert(Rules.flag(p, "KR") == "ok" and p.flag == "KR" and Rules.valid(p))
	for _, bad in ipairs({ "XX", "kr", 5, {} } :: { any }) do
		assert(Rules.flag(p, bad) ~= "ok" and p.flag == "KR", "A bad code keeps the old flag")
	end
	assert(Rules.flag(p, "") == "ok" and p.flag == nil, "An empty code takes it off")
end
