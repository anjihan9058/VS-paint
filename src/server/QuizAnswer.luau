--!strict
-- Only fixed prompt text leaves the server. Never store or echo a guess.
local Answer = {}
local initials = string.split("ㄱ ㄲ ㄴ ㄷ ㄸ ㄹ ㅁ ㅂ ㅃ ㅅ ㅆ ㅇ ㅈ ㅉ ㅊ ㅋ ㅌ ㅍ ㅎ", " ")
local function space(c: number): boolean
	return c == 32 or (c >= 9 and c <= 13) or c == 160 or c == 0x3000 or (c >= 0x2000 and c <= 0x200b)
end

local Text = if script
	then require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw").QuizText)
	else require("../shared/QuizText")
local clean = Text.clean

function Answer.valid(value: any): boolean
	return type(value) == "string" and #value <= 240 and utf8.len(value) ~= nil
end

function Answer.length(text: string): number
	return #clean(text)
end

-- Require the whole title in order. Allow a small number of mistyped Hangul syllables,
-- never a dropped word, a number swap or a list of keywords.
function Answer.matches(expected: string, value: any): boolean
	if not Answer.valid(value) then
		return false
	end
	local target, typed = clean(expected), clean(value)
	if #target == 0 or #target ~= #typed then
		return false
	end
	local allowance = math.min(2, math.floor(#target / 10))
	for i, code in ipairs(target) do
		if code ~= typed[i] then
			if allowance == 0 or code < 0xac00 or code > 0xd7a3 or typed[i] < 0xac00 or typed[i] > 0xd7a3 then
				return false
			end
			allowance -= 1
		end
	end
	return true
end

-- Hangul syllables fall apart into their letters, so 고래 is closer to 고래밥 than to 나무.
local function letters(codes: { number }): { number }
	local list = {}
	for _, c in ipairs(codes) do
		if c >= 0xac00 and c <= 0xd7a3 then
			local n = c - 0xac00
			table.insert(list, 0x1100 + math.floor(n / 588))
			table.insert(list, 0x1161 + math.floor(n % 588 / 28))
			if n % 28 > 0 then
				table.insert(list, 0x11a7 + n % 28)
			end
		else
			table.insert(list, c)
		end
	end
	return list
end

-- How alike a guess is written, from 0 to 100. Only a right answer reaches 100.
function Answer.near(expected: string, value: string): number
	if Answer.matches(expected, value) then
		return 100
	end
	local a, b = letters(clean(expected)), letters(clean(value))
	if #a == 0 or #b == 0 then
		return 0
	end
	local row = {}
	for j = 0, #b do
		row[j] = j
	end
	for i, x in ipairs(a) do
		local corner = row[0]
		row[0] = i
		for j, y in ipairs(b) do
			local above = row[j]
			row[j] = math.min(above + 1, row[j - 1] + 1, corner + (if x == y then 0 else 1))
			corner = above
		end
	end
	return math.clamp(math.floor((1 - row[#b] / math.max(#a, #b)) * 100), 0, 99)
end

-- Reveal initials, then a few syllables, keeping at least one blank in every phrase.
function Answer.hint(title: string, stage: number): string
	local korean = false
	for _, cp in utf8.codes(title) do
		if cp >= 0xac00 and cp <= 0xd7a3 then
			korean = true
			break
		end
	end
	if not korean then
		-- Only Hangul gets initial consonants. Hide Thai and Devanagari marks with their base letter.
		local out = {}
		local i = 0
		local reveal = false
		local joined = false
		for _, cp in utf8.codes(title) do
			if space(cp) then
				table.insert(out, " ")
			elseif
				joined
				or (cp >= 0x900 and cp <= 0x903)
				or (cp >= 0x93a and cp <= 0x93c)
				or (cp >= 0x93e and cp <= 0x94f)
				or (cp >= 0x951 and cp <= 0x957)
				or cp == 0x962
				or cp == 0x963
				or cp == 0xe31
				or (cp >= 0xe34 and cp <= 0xe3a)
				or (cp >= 0xe47 and cp <= 0xe4e)
			then
				joined = cp == 0x94d
				if reveal then
					table.insert(out, utf8.char(cp))
				end
			else
				i += 1
				reveal = i % 4 == 1 or (stage >= 1 and i % 4 == 3) or (stage >= 2 and i % 4 == 0)
				if i == 1 and utf8.len(title) == 1 then
					reveal = false
				end
				table.insert(out, if reveal then utf8.char(cp) else "_")
			end
		end
		return if i <= 1 then "_" else table.concat(out)
	end
	local parts = {}
	local pos = 0
	for _, c in utf8.codes(title) do
		if space(c) then
			table.insert(parts, " ")
		else
			pos += 1
			local initial = if c >= 0xac00 and c <= 0xd7a3
				then initials[math.floor((c - 0xac00) / 588) + 1]
				else utf8.char(c)
			local reveal = stage >= 2 and pos % 3 ~= 1 or stage == 1 and pos % 3 == 2
			table.insert(parts, if reveal then utf8.char(c) else initial)
		end
	end
	return table.concat(parts)
end

return table.freeze(Answer)
