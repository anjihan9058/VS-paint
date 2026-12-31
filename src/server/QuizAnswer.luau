--!strict
-- Only fixed prompt text leaves the server. Never store or echo a guess.
local Answer = {}
local initials = string.split("ㄱ ㄲ ㄴ ㄷ ㄸ ㄹ ㅁ ㅂ ㅃ ㅅ ㅆ ㅇ ㅈ ㅉ ㅊ ㅋ ㅌ ㅍ ㅎ", " ")
local function space(c: number): boolean
	return c == 32 or (c >= 9 and c <= 13) or c == 160 or c == 0x3000 or (c >= 0x2000 and c <= 0x200b)
end

local function clean(text: string): { number }
	local codes = {}
	for _, c in utf8.codes(string.lower(text)) do
		if not space(c) and c ~= 33 and c ~= 44 and c ~= 46 and c ~= 63 and c ~= 0x3002 then
			table.insert(codes, c)
		end
	end
	return codes
end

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
	if not string.find(title, "[\128-\255]") then
		local n = 0
		return (
			string.gsub(title, "%w", function(letter)
				n += 1
				local reveal = n % 4 == 1 or (stage >= 1 and n % 4 == 3) or (stage >= 2 and n % 4 == 0)
				return if reveal then letter else "_"
			end)
		)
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
