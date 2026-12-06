--!nonstrict
-- CoinService: spawns collectible coins in the public area and respawns them.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local QuestEvents = require(script.Parent.QuestEvents)

local CoinService = {}

local DataService
local remote
local folder
local rng = Random.new()

local function randomPosition(): Vector3
	local area = Config.CoinArea
	return Vector3.new(
		rng:NextNumber(area.MinX, area.MaxX),
		Config.CoinHeight,
		rng:NextNumber(area.MinZ, area.MaxZ)
	)
end

local function spawnCoin()
	local coin = Instance.new("Part")
	coin.Name = "Coin"
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.4, 3, 3) -- cylinder axis is X, so the disc faces sideways
	coin.Anchored = true
	coin.CanCollide = false
	coin.Material = Enum.Material.Neon
	coin.Color = Color3.fromRGB(255, 200, 40)
	coin.Position = randomPosition()

	local collected = false
	coin.Touched:Connect(function(hit)
		if collected then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not DataService.GetData(player) then
			return
		end
		collected = true
		local gained = DataService.AddCoins(player, Config.CoinValue)
		QuestEvents.Fire(player, "Coin", 1)
		remote:FireClient(player, gained, coin.Position)
		coin:Destroy()
		task.delay(Config.CoinRespawnSeconds, spawnCoin)
	end)

	CollectionService:AddTag(coin, "SpinCoin")
	coin.Parent = folder
end

function CoinService.Init(dataService)
	DataService = dataService

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	remote = Instance.new("RemoteEvent")
	remote.Name = "CoinCollected"
	remote.Parent = remotes

	folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = workspace

	for _ = 1, Config.CoinCount do
		spawnCoin()
	end
end

return CoinService
