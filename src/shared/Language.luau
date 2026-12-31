--!strict
local Korean = if script then require(script.Parent.Topics) else require("./Topics")
local English = if script then require(script.Parent.TopicsEn) else require("./TopicsEn")
local Language = {}
function Language.code(locale: string): string
	return if string.lower(string.sub(locale, 1, 2)) == "ko" then "ko" else "en"
end
function Language.topics(code: string?): { string }
	return if code == "en" then English else Korean
end
return table.freeze(Language)
