--!strict
local Korean = if script then require(script.Parent.Topics) else require("./Topics")
local English = if script then require(script.Parent.TopicsEn) else require("./TopicsEn")
local Language = {}
local packs: { [string]: { string } } = { ko = Korean, en = English }
local supported: { [string]: boolean } =
	{ ko = true, en = true, pt = true, es = true, fr = true, de = true, id = true, ja = true, th = true }
function Language.supports(code: any): boolean
	return type(code) == "string" and supported[code] == true
end
function Language.code(locale: string): string
	local code = string.lower(string.sub(locale, 1, 2))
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
