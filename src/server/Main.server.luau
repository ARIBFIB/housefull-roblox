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
local AmbientService = require(script.Parent.Services.AmbientService)
AmbientService.Init() -- din raat + baarish (change5); LightingService ke BAAD
DataService.Init()
PlotService.Init()
FurnitureService.Init(DataService, PlotService) -- creates ReplicatedStorage.Remotes
CoinService.Init(DataService)
JobService.Init(DataService) -- needs the Notify + CoinCollected remotes from above
CoinPad.Init(DataService)
ProgressionService.Init(DataService, PlotService) -- house upgrades + rebirth
IncomeService.Init(DataService, PlotService) -- passive income: Income Jar + offline earnings
MonetizationService.Init(DataService) -- Robux store: passes, products, boosts (needs the Remotes folder from above)

local DailyService = require(script.Parent.Services.DailyService)
DailyService.Init(DataService) -- daily reward streak (needs the Remotes folder from above)

local QuestService = require(script.Parent.Services.QuestService)
QuestService.Init(DataService) -- daily quests (needs the Remotes folder from above)

local AchievementService = require(script.Parent.Services.AchievementService)
AchievementService.Init(DataService) -- achievements / trophies (needs QuestEvents hooks from change13)

local TutorialService = require(script.Parent.Services.TutorialService)
TutorialService.Init(DataService) -- onboarding (needs QuestEvents hooks from change13)

local PetService = require(script.Parent.Services.PetService)
PetService.Init(DataService) -- pets (adds its bonus on top of the coin multiplier)

local LeaderboardService = require(script.Parent.Services.LeaderboardService)
LeaderboardService.Init(DataService) -- world leaderboard board

local SocialService = require(script.Parent.Services.SocialService)
SocialService.Init(DataService, PlotService) -- visit houses + likes

local UpgradeService = require(script.Parent.Services.UpgradeService)
UpgradeService.Init(DataService) -- upgrades (change21): speed, magnet, jar, coin bonus

local HudService = require(script.Parent.Services.HudService)
HudService.Init(DataService) -- total multiplier attribute for the HUD (change23)

local BankService = require(script.Parent.Services.BankService)
BankService.Init(DataService) -- bank + loans (change25); StabilityService se pehle

local FacilityService = require(script.Parent.Services.FacilityService)
FacilityService.Init(DataService) -- production buildings (change26); StabilityService se pehle

local UnlockService = require(script.Parent.Services.UnlockService)
UnlockService.Init(DataService) -- time-based unlocks (change27); StabilityService se pehle

local WorldService = require(script.Parent.Services.WorldService)
WorldService.Init(DataService, PlotService) -- open world (change28); StabilityService se pehle

local SpinService = require(script.Parent.Services.SpinService)
SpinService.Init(DataService) -- daily spin (change31); StabilityService se pehle

local DecorService = require(script.Parent.Services.DecorService)
DecorService.Init(DataService, PlotService) -- house decor (change32); StabilityService se pehle

local TitleService = require(script.Parent.Services.TitleService)
TitleService.Init(DataService) -- titles (change33)

local LeaderboardRewards = require(script.Parent.Services.LeaderboardRewards)
LeaderboardRewards.Init(DataService) -- top-3 daily gems (change33)

local LevelService = require(script.Parent.Services.LevelService)
LevelService.Init(DataService) -- player level + XP (change37); AnalyticsHooks se pehle

local EquipmentService = require(script.Parent.Services.EquipmentService)
EquipmentService.Init(DataService) -- inventory + equipment (change2); LevelService ke BAAD, AnalyticsHooks se pehle

local SkillService = require(script.Parent.Services.SkillService)
SkillService.Init(DataService) -- skill tree (change4); LevelService ke BAAD, AnalyticsHooks se pehle

local MissionService = require(script.Parent.Services.MissionService)
MissionService.Init(DataService) -- weekly + story missions (change5); AnalyticsHooks se pehle

local AssetLoader = require(script.Parent.Services.AssetLoader)
AssetLoader.Init() -- Creator Store models + safe load (change58); WorldService ke BAAD

local AnalyticsHooks = require(script.Parent.Services.AnalyticsHooks)
AnalyticsHooks.Init(DataService) -- analytics (change34); baaki sab services ke BAAD

local StabilityService = require(script.Parent.Services.StabilityService)
StabilityService.Init(DataService) -- settings save + remote monitor (change24); sab services ke BAAD

print(`[{Config.GameName}] Server started v{Config.Version}`)
