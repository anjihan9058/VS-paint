--!strict
-- Never store keys, cookies, PINs or access tokens here.
return table.freeze({
	-- Studio defaults to a disposable in-memory store. Set a separate test universe before opting in.
	StudioDataStore = false,
	StudioAdmin = true,
	UniverseId = 10795823449,
	FreeFormReviewed = true,
	LiveCommerce = false,
	-- Coins sold for Robux. Paste each developer product ID here; 0 keeps a pack out of the shop.
	-- Robux prices live in the Creator Dashboard. Add a new pack instead of changing one that has been sold.
	CoinPacks = {
		{ key = "coins500", coins = 500, id = 0 },
		{ key = "coins1100", coins = 1100, id = 0 },
		{ key = "coins3000", coins = 3000, id = 0 },
		{ key = "coins6500", coins = 6500, id = 0 },
	},
	AdminUserIds = {} :: { [number]: boolean },
	-- Not used by the shop any more: everything is bought with coins.
	PassIds = {
		fine = 0,
		paint = 0,
		artist = 0,
		titleComet = 0,
		paperPeach = 0,
		nameLagoon = 0,
		frameStar = 0,
		outfitHalfcat = 0,
		outfitCubist = 0,
		gearWings = 0,
		gearJet = 0,
		trailRainbow = 0,
		titleRainbow = 0,
	},
})
