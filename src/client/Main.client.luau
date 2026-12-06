--!nonstrict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local ShopUI = require(script.Parent.ShopUI)
local HUD = require(script.Parent.HUD)
local Placement = require(script.Parent.Placement)
local JobsUI = require(script.Parent.JobsUI)
local StoreUI = require(script.Parent.StoreUI)
local ProgressUI = require(script.Parent.ProgressUI)

ShopUI.Init()
HUD.Init()
Placement.Init()
JobsUI.Init()
StoreUI.Init()
ProgressUI.Init()

local DailyUI = require(script.Parent.DailyUI)
DailyUI.Init()

local QuestUI = require(script.Parent.QuestUI)
QuestUI.Init()

local AchievementUI = require(script.Parent.AchievementUI)
AchievementUI.Init()

local TutorialUI = require(script.Parent.TutorialUI)
TutorialUI.Init()

local PetUI = require(script.Parent.PetUI)
PetUI.Init()

local SocialUI = require(script.Parent.SocialUI)
SocialUI.Init()

print(`[{Config.GameName}] Client started v{Config.Version}`)
