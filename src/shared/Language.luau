--!strict
local Korean = if script then require(script.Parent.Topics) else require("./Topics")
local English = if script then require(script.Parent.TopicsEn) else require("./TopicsEn")
local Language = {}
local packs: { [string]: { string } } = { ko = Korean, en = English }
Language.extra = table.freeze(string.split("pt es fr de id ja th ru tr vi zh zt tl it pl ms nl hi", " "))
local supported: { [string]: boolean } = { ko = true, en = true }
for _, code in ipairs(Language.extra) do
	supported[code] = true
end
function Language.supports(code: any): boolean
	return type(code) == "string" and supported[code] == true
end
function Language.code(locale: string): string
	local tag = string.gsub(string.lower(locale), "_", "-")
	local code = string.match(tag, "^[^-]+") or ""
	if code == "fil" then
		return "tl"
	end
	if code == "zh" then
		for part in string.gmatch(tag, "[^-]+") do
			if part == "hans" then
				return "zh"
			end
			if part == "hant" or part == "tw" or part == "mo" or part == "hk" then
				return "zt"
			end
		end
	end
	if code == "in" then
		code = "id"
	end
	return if supported[code] then code else "en"
end
function Language.topics(code: string?): { string }
	if not code or not supported[code] then
		return Korean
	end
	if not packs[code] then
		local name = "Topics_" .. code
		packs[code] = if script then require(script.Parent:WaitForChild(name)) else require("./" .. name)
	end
	return packs[code]
end
return table.freeze(Language)
