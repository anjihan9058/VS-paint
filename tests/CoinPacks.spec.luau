--!strict
-- Runs the real purchase and profile services with stand-ins for Roblox: every paid receipt gives its coins once.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Economy = require("../src/server/Economy")
local Rules = require("../src/server/ProfileRules")

local function load(path: string, modules: any, game: any, more: any): any
	local env: any = { game = game, script = { Parent = {} }, warn = function() end }
	for name in pairs(modules) do
		env.script.Parent[name] = name
	end
	env.require = function(name: string)
		return assert(modules[name], name)
	end
	for key, value in pairs(more or {}) do
		env[key] = value
	end
	return luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = env })()
end

local function signal(): any
	local list: { any } = {}
	return {
		Connect = function(_: any, fn: any)
			table.insert(list, fn)
		end,
		fire = function(...: any)
			for _, fn in ipairs(list) do
				fn(...)
			end
		end,
	}
end

local function shop(live: boolean, universe: number): (any, any)
	local market: any = {
		PromptProductPurchaseFinished = signal(),
		PromptGamePassPurchaseFinished = signal(),
		prompts = {},
	}
	function market:PromptProductPurchase(_: any, id: number)
		table.insert(self.prompts, id)
	end
	local game: any = { GameId = 7 }
	function game:GetService(name: string)
		return if name == "MarketplaceService" then market else { PlayerRemoving = signal() }
	end
	local config = {
		UniverseId = universe,
		LiveCommerce = live,
		PassIds = {},
		CoinPacks = {
			{ key = "small", coins = 500, id = 11 },
			{ key = "unset", coins = 900, id = 0 },
			{ key = "twice", coins = 9000, id = 11 },
			{ key = "large", coins = 3000, id = 13 },
		},
	}
	local decision = { PurchaseGranted = "granted", NotProcessedYet = "later" }
	local commerce = load("src/server/MonetizationService.luau", { ServerConfig = config, Economy = Economy }, game, {
		Enum = { ProductPurchaseDecision = decision },
	})
	return commerce, market
end

return function()
	local disk: { [string]: any } = {}
	local down, lost = false, false
	local store = {
		read = function(key: string)
			return not down, disk[key]
		end,
		update = function(key: string, change: any)
			if down then
				return false, nil
			end
			local saved = change(disk[key])
			disk[key] = saved or disk[key]
			-- The write arrived, but the answer did not.
			return not lost, saved
		end,
	}
	local Profile = load("src/server/ProfileService.luau", { Storage = store, ProfileRules = Rules }, nil, nil)
	local commerce, market = shop(true, 7)
	commerce.receipts(function(receipt: any, pack: any)
		return (Profile.credit(receipt.PlayerId, receipt.PurchaseId, pack.coins, receipt.CurrencySpent))
	end)
	local function receive(id: string, product: number): string
		return market.ProcessReceipt({ PlayerId = 5, PurchaseId = id, ProductId = product, CurrencySpent = 49 })
	end
	local function coins(): number
		return if disk["u/5"] then disk["u/5"].coins else 0
	end

	-- Unset and repeated products are not offered.
	assert(#commerce.packs == 2 and commerce.packs[1].key == "small" and commerce.packs[2].key == "large")
	-- A receipt can arrive before the profile is loaded, and again afterwards.
	assert(receive("a", 11) == "granted" and coins() == 500)
	assert(receive("a", 11) == "granted" and coins() == 500)
	assert(receive("b", 13) == "granted" and coins() == 3500)
	-- Storage trouble leaves the receipt open. The next delivery pays exactly once.
	down = true
	assert(receive("c", 11) == "later" and coins() == 3500)
	down = false
	assert(receive("c", 11) == "granted" and coins() == 4000)
	lost = true
	assert(receive("d", 11) == "later" and coins() == 4500)
	lost = false
	assert(receive("d", 11) == "granted" and coins() == 4500)
	-- Unknown products are never swallowed.
	assert(receive("e", 99) == "later" and coins() == 4500)

	-- One window at a time, and only for packs on sale.
	local player = { UserId = 5 }
	assert(commerce.promptPack(player, "unset") ~= "ok" and commerce.promptPack(player, "nothing") ~= "ok")
	assert(commerce.promptPack(player, "small") == "ok" and commerce.promptPack(player, "large") ~= "ok")
	market.PromptProductPurchaseFinished.fire(5, 11, true)
	assert(coins() == 4500, "A closed window is not a payment")
	assert(commerce.promptPack(player, "large") == "ok" and #market.prompts == 2)

	-- With sales off nothing is offered, but an open receipt is still paid.
	local quiet, still = shop(false, 7)
	quiet.receipts(function()
		return true
	end)
	assert(#quiet.packs == 0 and still.ProcessReceipt({ ProductId = 11 }) == "granted")
	-- In another experience the IDs mean nothing.
	assert(#shop(true, 8).packs == 0)
end
