--!strict
-- Never store keys, cookies, PINs or access tokens here.
return table.freeze({
	-- Studio defaults to a disposable in-memory store. Set a separate test universe before opting in.
	StudioDataStore = false,
	StudioAdmin = true,
	UniverseId = 10795823449,
	FreeFormReviewed = true,
	LiveCommerce = false,
	AdminUserIds = {} :: { [number]: boolean },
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
