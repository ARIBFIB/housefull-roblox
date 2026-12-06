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

print(`[{Config.GameName}] Client started v{Config.Version}`)
