--!nonstrict
-- Shared settings used by both server and client.
local Config = {
	GameName = "Housefull",
	Version = "0.37.0",

	-- Data
	DataStoreName = "HousefullPlayerData_v1",
	StartingCoins = 0,
	AutosaveSeconds = 60,
	SaveRetries = 3,

	-- Bonus pad (small reward, slow cooldown)
	CoinPadReward = 5,
	CoinPadCooldown = 3,

	-- Collectible coins
	CoinCount = 30,
	CoinValue = 5,
	CoinRespawnSeconds = 8,
	CoinHeight = 3,
	CoinArea = { MinX = -110, MaxX = 110, MinZ = -55, MaxZ = 90 },

	-- Plots
	PlotCount = 12,
	PlotColumns = 4,
	PlotSize = 50, -- studs, square
	PlotSpacing = 16, -- gap between plots
	PlotsOrigin = Vector3.new(0, 0, -90), -- center of the first row

	-- Furniture
	MaxPlacedFurniture = 60,
}

return Config
