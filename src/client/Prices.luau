--!strict
local T = require(script.Parent.Locale).text
-- Robux prices, asked for by the viewing client so regional and optimized prices match the Roblox purchase window.
local Market = game:GetService("MarketplaceService")
local Prices = {}
local cache: { [string]: { at: number, label: string, active: boolean } } = {}

-- 2500 reads as 2,500.
function Prices.number(value: number): string
	local groups = string.gsub(string.reverse(tostring(value)), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(groups), "^,", ""))
end

-- Yields. Returns the caption and whether the product can be bought now.
function Prices.get(id: number, kind: Enum.InfoType): (string, boolean)
	local key = kind.Name .. id
	local last = cache[key]
	if last and os.clock() - last.at < 60 then
		return last.label, last.active
	end
	local ok, info = pcall(function()
		return Market:GetProductInfoAsync(id, kind)
	end)
	if not ok or not info then
		return T("다시 조회"), false
	end
	local active = info.IsForSale == true and type(info.PriceInRobux) == "number"
	local label = if active then tostring(info.PriceInRobux) .. " Robux" else T("판매 중지")
	cache[key] = { at = os.clock(), label = label, active = active }
	return label, active
end

return Prices
