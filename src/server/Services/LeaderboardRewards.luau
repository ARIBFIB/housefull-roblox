--!nonstrict
-- LeaderboardRewards (change33): "Most Rebirths" global board ke top 3 ko roz gems (rank 1/2/3 = 5/3/2).
-- Din UTC se badalta hai. Join par aur har 10 minute check hota hai. DataStore band ho (Studio) to kuch nahi hota.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardRewards = {}

local STORE_NAME = "Housefull_LB_Rebirths_v1" -- LeaderboardService wala hi board
local GEMS_BY_RANK = { 5, 3, 2 }
local CACHE_SECONDS = 300
local CHECK_SECONDS = 600
local DAY = 86400

local DataService
local remotes
local cache = { At = -1e9, Top = {} }

local function today(): number
	return math.floor(os.time() / DAY)
end

local function top3()
	if os.clock() - cache.At < CACHE_SECONDS then
		return cache.Top
	end
	cache.At = os.clock() -- fail ho to bhi dobara dobara request na jaye
	local ok, result = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(STORE_NAME)
		local pages = store:GetSortedAsync(false, 3)
		local list = {}
		for _, entry in pages:GetCurrentPage() do
			local userId = tonumber(entry.key)
			if userId and entry.value > 0 then
				table.insert(list, userId)
			end
		end
		return list
	end)
	if ok then
		cache.Top = result
	end
	return cache.Top
end

local function tryReward(player: Player)
	local top = top3() -- yield ho sakta hai; din ka check uske BAAD (double reward se bachne ke liye)
	if not player.Parent then
		return
	end
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local day = today()
	if data.LbRewardDay == day then
		return
	end
	local rank = table.find(top, player.UserId)
	if not rank then
		return
	end
	data.LbRewardDay = day
	local gems = GEMS_BY_RANK[rank]
	DataService.AddGems(player, gems)
	remotes.Notify:FireClient(player, `Leaderboard reward: #{rank} in Most Rebirths! +{gems} gems`)
	task.spawn(DataService.Save, player)
end

function LeaderboardRewards.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	DataService.OnLoaded(function(player)
		task.spawn(function()
			task.wait(10) -- board refresh ko mauqa
			tryReward(player)
		end)
	end)

	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				task.spawn(tryReward, player)
			end
		end
	end)
end

return LeaderboardRewards