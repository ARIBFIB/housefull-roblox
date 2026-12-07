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

-- Upgrades (change21): MenuBar se pehle
local UpgradeUI = require(script.Parent.UpgradeUI)
UpgradeUI.Init()

-- Settings (change20): MenuBar se pehle banana zaroori hai
local SettingsUI = require(script.Parent.SettingsUI)
SettingsUI.Init()

-- Bank (change25): MenuBar se pehle
local BankUI = require(script.Parent.BankUI)
BankUI.Init()

-- Facilities (change26): MenuBar se pehle
local FacilityUI = require(script.Parent.FacilityUI)
FacilityUI.Init()

-- Daily Spin (change31): MenuBar se pehle
local SpinUI = require(script.Parent.SpinUI)
SpinUI.Init()

-- Decor + Event banner (change32): MenuBar se pehle
local DecorUI = require(script.Parent.DecorUI)
DecorUI.Init()

local EventBanner = require(script.Parent.EventBanner)
EventBanner.Init()

-- Titles (change33): MenuBar se pehle
local TitlesUI = require(script.Parent.TitlesUI)
TitlesUI.Init()

-- Pet Fusion (change35): MenuBar se pehle
local PetFusionUI = require(script.Parent.PetFusionUI)
PetFusionUI.Init()

-- World (change28): UnlockUI se PEHLE (Map button ko unlock hide kare)
local WorldUI = require(script.Parent.WorldUI)
WorldUI.Init()

-- Player Level + XP (change37): MenuBar se pehle (panel "ek waqt me ek panel" rule me aata hai)
local LevelUI = require(script.Parent.LevelUI)
LevelUI.Init()

-- Gear / Equipment (change2): UnlockUI aur MenuBar se pehle
local EquipmentUI = require(script.Parent.EquipmentUI)
EquipmentUI.Init()

-- Skill Tree (change4): MenuBar se pehle
local SkillUI = require(script.Parent.SkillUI)
SkillUI.Init()

-- Missions: weekly + story (change5): MenuBar se pehle
local MissionUI = require(script.Parent.MissionUI)
MissionUI.Init()

-- Unlocks (change27): sab menu UIs ke BAAD, MenuBar se pehle
local UnlockUI = require(script.Parent.UnlockUI)
UnlockUI.Init()

-- Unified menu bar (change18): sab UIs ke baad init karo
local MenuBar = require(script.Parent.MenuBar)
MenuBar.Init()

-- Button feedback (change19): MenuBar ke baad init karo
local UIPolish = require(script.Parent.UIPolish)
UIPolish.Init()

-- Reward feedback (change22): toasts + coin effects
local Toast = require(script.Parent.Toast)
Toast.Init()
local CollectFX = require(script.Parent.CollectFX)
CollectFX.Init()

-- HUD (change23)
local HudPanel = require(script.Parent.HudPanel)
HudPanel.Init()

-- Settings save (change24)
local SettingsSync = require(script.Parent.SettingsSync)
SettingsSync.Init()

-- Animation system (change5): character, camera, UI, rewards, world, furniture. Sab sirf visual (client-side).
-- Har module alag thread + pcall me: ek me galti ho to baaki aur game chalta rahe (Output me [Animation] warning aati hai).
for _, moduleName in { "AnimQuality", "CharacterAnim", "CharacterMove", "CameraFX", "UIMotion", "RewardFX", "WorldAnim", "PlaceFX", "MoveFX", "ActionFX", "RegionAnim", "EquipVisual", "BuildingFX", "ClaimFX", "AudioDirector" } do
	task.spawn(function()
		local ok, module = pcall(require, script.Parent[moduleName])
		if not ok or type(module) ~= "table" or not module.Init then
			warn(`[Animation] {moduleName} load nahi hua: {module}`)
			return
		end
		local ok2, err = pcall(module.Init)
		if not ok2 then
			warn(`[Animation] {moduleName}.Init fail: {err}`)
		end
	end)
end

print(`[{Config.GameName}] Client started v{Config.Version}`)
