--!nonstrict
-- Server entry point. Modules are started from here, in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.Services.DataService)
local PlotService = require(script.Parent.Services.PlotService)
local FurnitureService = require(script.Parent.Services.FurnitureService)
local CoinService = require(script.Parent.Services.CoinService)
local JobService = require(script.Parent.Services.JobService)
local LightingService = require(script.Parent.Services.LightingService)
local CoinPad = require(script.Parent.Services.CoinPad)
local ProgressionService = require(script.Parent.Services.ProgressionService)
local IncomeService = require(script.Parent.Services.IncomeService)
local MonetizationService = require(script.Parent.Services.MonetizationService)

LightingService.Init()
DataService.Init()
PlotService.Init()
FurnitureService.Init(DataService, PlotService) -- creates ReplicatedStorage.Remotes
CoinService.Init(DataService)
JobService.Init(DataService) -- needs the Notify + CoinCollected remotes from above
CoinPad.Init(DataService)
ProgressionService.Init(DataService, PlotService) -- house upgrades + rebirth
IncomeService.Init(DataService, PlotService) -- passive income: Income Jar + offline earnings
MonetizationService.Init(DataService) -- Robux store: passes, products, boosts (needs the Remotes folder from above)

print(`[{Config.GameName}] Server started v{Config.Version}`)
