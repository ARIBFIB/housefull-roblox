--!nonstrict
-- SocialService: visit other players' houses, like them, show a "Likes" tag above each house.
-- Data lives in data.Social = { Likes = received, Day = utc day, Given = { userId strings liked today } }.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)

local SocialService = {}

local DAY = 86400
local LIKE_REWARD = 5 -- coins for the person who likes
local LIKE_REWARD_LIMIT = 5 -- rewarded likes per day
local ACTION_COOLDOWN = 1.5

local DataService
local PlotService
local remotes
local lastAction = {}

local function today(): number
	return math.floor(os.time() / DAY)
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	local rec = data.Social
	if type(rec) ~= "table" then
		rec = { Likes = 0, Day = 0, Given = {} }
		data.Social = rec
	end
	rec.Likes = tonumber(rec.Likes) or 0
	if type(rec.Given) ~= "table" then
		rec.Given = {}
	end
	if rec.Day ~= today() then
		rec.Day = today()
		rec.Given = {}
	end
	return rec
end

local function notify(player: Player, text: string)
	if remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < ACTION_COOLDOWN then
		return true
	end
	lastAction[player] = now
	return false
end

-- "Likes: N" billboard above the player's plot
local function updateTag(player: Player)
	local rec = record(player)
	local plot = PlotService.GetPlot(player)
	local floor = plot and plot:FindFirstChild("Floor")
	if not rec or not floor then
		return
	end
	local tag = floor:FindFirstChild("LikesTag")
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "LikesTag"
		tag.Adornee = floor
		tag.Size = UDim2.fromOffset(170, 38)
		tag.StudsOffset = Vector3.new(0, 16, 0)
		tag.AlwaysOnTop = true
		tag.MaxDistance = 140
		tag.Parent = floor

		local text = Instance.new("TextLabel")
		text.Name = "Text"
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
		text.BackgroundTransparency = 0.2
		text.TextColor3 = Color3.fromRGB(255, 120, 150)
		text.Font = Enum.Font.GothamBold
		text.TextSize = 20
		text.Parent = tag
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = text
	end
	tag.Text.Text = `Likes: {rec.Likes}`
end

local function push(player: Player)
	local me = record(player)
	if not me then
		return
	end
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local data = DataService.GetData(other)
			local rec = data and record(other)
			if rec then
				table.insert(list, {
					UserId = other.UserId,
					Name = other.Name,
					Likes = rec.Likes,
					House = Progression.LevelDef(data.HouseLevel).Name,
					Liked = table.find(me.Given, tostring(other.UserId)) ~= nil,
				})
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Likes > b.Likes
	end)
	remotes.SocialState:FireClient(player, { Players = list, MyLikes = me.Likes })
end

local function teleportNextTo(player: Player, target: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local plot = PlotService.GetPlot(target)
	local floor = plot and plot:FindFirstChild("Floor")
	if not root or not floor then
		return false
	end
	local position = floor.Position + Vector3.new(0, 5, Config.PlotSize / 2 + 6)
	character:PivotTo(CFrame.lookAt(position, Vector3.new(floor.Position.X, position.Y, floor.Position.Z)))
	return true
end

local function onVisit(player: Player, userId)
	if typeof(userId) ~= "number" or tooFast(player) then
		return
	end
	if userId == 0 or userId == player.UserId then
		if teleportNextTo(player, player) then
			notify(player, "Welcome home!")
		end
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if not target or not DataService.GetData(target) then
		notify(player, "That player is not here anymore.")
		return
	end
	if teleportNextTo(player, target) then
		notify(player, `Visiting {target.Name}'s house. You can like it from the Visit menu!`)
	else
		notify(player, `{target.Name}'s house is not ready yet.`)
	end
end

local function onLike(player: Player, userId)
	if typeof(userId) ~= "number" or tooFast(player) then
		return
	end
	if userId == player.UserId then
		notify(player, "You cannot like your own house.")
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	local me = record(player)
	local them = target and record(target)
	if not me or not them then
		return
	end
	local key = tostring(userId)
	if table.find(me.Given, key) then
		notify(player, "You already liked this house today. Come back tomorrow!")
		return
	end

	table.insert(me.Given, key)
	them.Likes += 1

	-- change32: ghar ke malik ko bhi chhota inaam (roz max 10 likes tak, taake alt-accounts se farm na ho)
	local OWNER_REWARD = 8
	local OWNER_REWARD_LIMIT = 10
	if them.RewardDay ~= today() then
		them.RewardDay = today()
		them.RewardCount = 0
	end
	if (tonumber(them.RewardCount) or 0) < OWNER_REWARD_LIMIT then
		them.RewardCount = (tonumber(them.RewardCount) or 0) + 1
		DataService.AddCoins(target, OWNER_REWARD, true)
		notify(target, `+{OWNER_REWARD} coins because someone liked your house!`)
	end

	if #me.Given <= LIKE_REWARD_LIMIT then
		DataService.AddCoins(player, LIKE_REWARD, true)
		notify(player, `You liked {target.Name}'s house! +{LIKE_REWARD} coins`)
	else
		notify(player, `You liked {target.Name}'s house!`)
	end
	notify(target, `{player.Name} liked your house! You have {them.Likes} likes.`)

	updateTag(target)
	push(player)
	push(target)
	task.spawn(DataService.Save, target)
	task.spawn(DataService.Save, player)
end

function SocialService.Init(dataService, plotService)
	DataService = dataService
	PlotService = plotService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "SocialState", "SocialRequest", "SocialVisit", "SocialLike" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.SocialVisit.OnServerEvent:Connect(onVisit)
	remotes.SocialLike.OnServerEvent:Connect(onLike)
	remotes.SocialRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	DataService.OnLoaded(function(player)
		-- the plot can be assigned a moment after the data loads
		for _ = 1, 50 do
			if not player.Parent or PlotService.GetPlot(player) then
				break
			end
			task.wait(0.2)
		end
		if player.Parent then
			updateTag(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
	end)
end

return SocialService