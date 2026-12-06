--!nonstrict
-- CoinPad: a glowing pad near spawn that gives coins when touched (for testing).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local CoinPad = {}

function CoinPad.Init(DataService)
	local pad = Instance.new("Part")
	pad.Name = "CoinPad"
	pad.Anchored = true
	pad.Size = Vector3.new(8, 1, 8)
	pad.Position = Vector3.new(0, 0.5, 20)
	pad.Material = Enum.Material.Neon
	pad.Color = Color3.fromRGB(255, 200, 40)
	pad.Parent = workspace

	local lastTouch = {}

	pad.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		local now = os.clock()
		if lastTouch[player] and now - lastTouch[player] < Config.CoinPadCooldown then
			return
		end
		lastTouch[player] = now
		DataService.AddCoins(player, Config.CoinPadReward)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastTouch[player] = nil
	end)
end

return CoinPad