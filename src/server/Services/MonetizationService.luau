--!nonstrict
-- MonetizationService: game passes, developer products (Robux), boosts, coin multiplier.
-- Server-authoritative: the client only asks, the server prompts, verifies and grants.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Events = require(ReplicatedStorage.Shared.Events)

local MonetizationService = {}

local DataService
local remotes = {}
local owned = {} -- [Player] = { [passKey] = true }
local lastAction = {} -- [Player] = os.clock()
local productById = {} -- [productId] = product def

local ACTION_COOLDOWN = 0.4

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

function MonetizationService.Owns(player: Player, key: string): boolean
	local list = owned[player]
	return list ~= nil and list[key] == true
end

-- x1 base + passes + boost + Premium. Used by DataService.AddCoins for every earned coin.
function MonetizationService.GetMultiplier(player: Player): number
	local total = 1
	for key, def in Monetization.Passes do
		if MonetizationService.Owns(player, key) then
			total += def.Bonus
		end
	end
	local data = DataService.GetData(player)
	if data and data.BoostUntil > os.time() then
		total += Monetization.BoostBonus
	end
	if data then
		total += Progression.RebirthBonus(data.Rebirths)
	end
	total += Events.Bonus() -- change32: Weekend Boost
	if player.MembershipType == Enum.MembershipType.Premium then
		total += Monetization.PremiumBonus
	end
	return total
end

-- Replicates what the client UI needs through player attributes.
local function refreshAttributes(player: Player)
	player:SetAttribute("CoinMultiplier", MonetizationService.GetMultiplier(player))
	for key in Monetization.Passes do
		player:SetAttribute("Owns_" .. key, MonetizationService.Owns(player, key))
	end
end

local function checkPasses(player: Player)
	for key, def in Monetization.Passes do
		if def.Id ~= 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.Id)
			end)
			if ok then
				if has and owned[player] then
					owned[player][key] = true
				end
			else
				warn(`[Monetization] Could not check pass {key} for {player.Name}: {has}`)
			end
		end
	end
	if player.Parent then
		refreshAttributes(player)
	end
end

local function onPassFinished(player: Player, passId: number, wasPurchased: boolean)
	if not wasPurchased or not owned[player] then
		return
	end
	for key, def in Monetization.Passes do
		if def.Id ~= 0 and def.Id == passId then
			owned[player][key] = true
			refreshAttributes(player)
			notify(player, `Thank you! {def.Name} unlocked.`)
		end
	end
end

-- Called by Roblox after every developer-product purchase. Must be safe to run twice for the same purchase.
local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataService.GetData(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local receiptId = tostring(info.PurchaseId)
	if DataService.HasReceipt(player, receiptId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local def = productById[info.ProductId]
	if not def then
		warn(`[Monetization] Unknown product id {info.ProductId} - not granting`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if def.Kind == "Coins" then
		DataService.AddCoins(player, def.Amount, true) -- raw: bought coins are never multiplied
		notify(player, `+{def.Amount} coins! Thank you!`)
	elseif def.Kind == "Gems" then
		DataService.AddGems(player, def.Amount)
		notify(player, `+{def.Amount} gems! Thank you!`)
	elseif def.Kind == "Boost" then
		DataService.AddBoostSeconds(player, def.Minutes * 60)
		notify(player, `{def.Name} active! Thank you!`)
	else
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	DataService.AddReceipt(player, receiptId)
	refreshAttributes(player)

	-- Save right away so a crash cannot lose paid items. In Studio, saving may be off - do not block testing.
	if not DataService.Save(player) and not RunService:IsStudio() then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries; the receipt id above prevents a double grant
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function onStoreAction(player: Player, action, key)
	if typeof(action) ~= "string" or typeof(key) ~= "string" then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < ACTION_COOLDOWN then
		return
	end
	lastAction[player] = now
	if not DataService.GetData(player) then
		return
	end

	if action == "Pass" then
		local def = Monetization.Passes[key]
		if not def then
			return
		end
		if def.Id == 0 then
			notify(player, "This pass is not set up yet.")
		elseif MonetizationService.Owns(player, key) then
			notify(player, "You already own this.")
		else
			MarketplaceService:PromptGamePassPurchase(player, def.Id)
		end
	elseif action == "Product" then
		local def = Monetization.Products[key]
		if not def then
			return
		end
		if def.Id == 0 then
			notify(player, "This item is not set up yet.")
		else
			MarketplaceService:PromptProductPurchase(player, def.Id)
		end
	elseif action == "Gems" then
		local def = Monetization.GemShop[key]
		if not def then
			return
		end
		if DataService.TrySpendGems(player, def.GemPrice) then
			DataService.AddBoostSeconds(player, def.Minutes * 60)
			refreshAttributes(player)
			notify(player, `{def.Name} active!`)
		else
			notify(player, `You need {def.GemPrice} gems.`)
		end
	end
end

function MonetizationService.Init(dataService)
	DataService = dataService

	local folder = ReplicatedStorage:WaitForChild("Remotes")
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.StoreAction = Instance.new("RemoteEvent")
	remotes.StoreAction.Name = "StoreAction"
	remotes.StoreAction.Parent = folder
	remotes.StoreAction.OnServerEvent:Connect(onStoreAction)

	for _, def in Monetization.Products do
		if def.Id ~= 0 then
			productById[def.Id] = def
		end
	end

	DataService.SetMultiplierProvider(MonetizationService.GetMultiplier)

	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassFinished)

	local function onAdded(player: Player)
		owned[player] = {}
		refreshAttributes(player)
		task.spawn(checkPasses, player)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		lastAction[player] = nil
	end)

	-- Keeps the multiplier correct when a boost runs out
	task.spawn(function()
		while true do
			task.wait(5)
			for _, player in Players:GetPlayers() do
				if owned[player] then
					refreshAttributes(player)
				end
			end
		end
	end)
end

return MonetizationService
