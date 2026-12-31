--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Language = require(Shared:WaitForChild("Language"))
local code = Language.code(game:GetService("Players").LocalPlayer.LocaleId)
local words: { [string]: string } = if code == "ko" then {} else require(script.Parent:WaitForChild("Words_" .. code))
local function text(value: string): string
	return words[value] or value
end
-- Translate only known server templates. Never search and replace parts of usernames.
local function message(value: string): string
	if code == "ko" or words[value] then
		return text(value)
	end
	local before, count, after = string.match(value, "^(.-)(%d+)(.-)$")
	if before and count and after then
		if after == "분 뒤에 다시 입어볼 수 있어요." then
			return string.format(text("%d분 뒤에 다시 입어볼 수 있어요."), tonumber(count))
		end
		return text(before) .. count .. text(after)
	end
	local item, suffix = string.match(value, "^(.+)( 획득! 바로 착용했어요.)$")
	if item and suffix then
		return text(item) .. text(suffix)
	end
	return value
end
return table.freeze({ code = code, topics = Language.topics(code), text = text, message = message })
