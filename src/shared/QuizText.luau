--!strict
-- Shared by the typing counter and server. Keep every word and digit.
local Text = {}
local folds: { [number]: string } = {}
for ascii, letters in pairs({
	a = "ÀÁÂÃÄÅàáâãäå",
	e = "ÈÉÊËèéêë",
	i = "ÌÍÎÏìíîï",
	o = "ÒÓÔÕÖòóôõö",
	u = "ÙÚÛÜùúûü",
	c = "Çç",
	n = "Ññ",
	y = "ÝŸýÿ",
	ss = "ßẞ",
	oe = "œŒ",
	ae = "æÆ",
}) do
	for _, cp in utf8.codes(letters) do
		folds[cp] = ascii
	end
end
local function skip(c: number): boolean
	return c <= 32
		or c == 160
		or c == 0x3000
		or (c >= 0x2000 and c <= 0x200b)
		or (c >= 0x300 and c <= 0x36f)
		or c == 33
		or c == 44
		or c == 46
		or c == 63
		or c == 0x3002
		or c == 0x3001
		or c == 39
		or c == 0x2019
		or c == 45
		or c == 0x30fb
		or c == 0xff01
		or c == 0xff1f
end
function Text.clean(value: string): { number }
	local result = {}
	local raw = string.gsub(value, "ํา", "ำ")
	for _, c in utf8.codes(raw) do
		local n = if c >= 0xff01 and c <= 0xff5e then c - 0xfee0 else c
		if not skip(n) then
			if folds[n] then
				for _, letter in utf8.codes(folds[n]) do
					table.insert(result, letter)
				end
			else
				table.insert(result, if n >= 65 and n <= 90 then n + 32 else n)
			end
		end
	end
	return result
end
function Text.length(value: string): number
	return #Text.clean(value)
end
return table.freeze(Text)
