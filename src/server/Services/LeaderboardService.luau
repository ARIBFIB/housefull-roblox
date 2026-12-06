--!nonstrict
-- LeaderboardService: two global boards (Richest, Most Rebirths) saved in OrderedDataStores
-- and drawn on a big board in the world. If DataStores are off (Studio without API access),
-- the board shows the players of the current server instead.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local LeaderboardService = {}

local REFRESH_SECONDS = 60
local ROWS = 8
local BOARD_POSITION = Vector3.new(0, 7.5, 45) -- in front of the spawn, facing it

local DataService

local boards = {
	{ Key = "Coins", Title = "RICHEST", Store = "Housefull_LB_Coins_v1", Value = function(data) return data.Coins or 0 end },
	{ Key = "Rebirths", Title = "MOST REBIRTHS", Store = "Housefull_LB_Rebirths_v1", Value = function(data) return data.Rebirths or 0 end },
}

local nameCache = {}
local lastWritten = {} -- [boardKey] = { [userId] = value }
local textLabels = {} -- [boardKey] = TextLabel

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function nameFor(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, result = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local name = if ok then result else `Player{userId}`
	nameCache[userId] = name
	return name
end

for _, board in boards do
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.Store)
	end)
	board.Ordered = if ok then store else nil
	lastWritten[board.Key] = {}
end

local function publish()
	for _, player in Players:GetPlayers() do
		local data = DataService.GetData(player)
		if data then
			for _, board in boards do
				local value = math.floor(board.Value(data))
				if board.Ordered and value > 0 and lastWritten[board.Key][player.UserId] ~= value then
					local ok, err = pcall(function()
						board.Ordered:SetAsync(tostring(player.UserId), value)
					end)
					if ok then
						lastWritten[board.Key][player.UserId] = value
					else
						warn(`[Leaderboard] save failed ({board.Key}): {err}`)
					end
				end
			end
		end
	end
end

-- Returns { {Name, Value}, ... } sorted high to low
local function fetch(board)
	if board.Ordered then
		local ok, pages = pcall(function()
			return board.Ordered:GetSortedAsync(false, ROWS)
		end)
		if ok then
			local list = {}
			for _, entry in pages:GetCurrentPage() do
				local userId = tonumber(entry.key)
				if userId and entry.value > 0 then
					table.insert(list, { Name = nameFor(userId), Value = entry.value })
				end
			end
			return list, true
		end
	end
	-- Fallback: players in this server
	local list = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.GetData(player)
		if data then
			local value = math.floor(board.Value(data))
			if value > 0 then
				table.insert(list, { Name = player.Name, Value = value })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Value > b.Value
	end)
	return list, false
end

local function render(board, list, global: boolean)
	local label = textLabels[board.Key]
	if not label then
		return
	end
	local lines = {}
	for i = 1, ROWS do
		local entry = list[i]
		if entry then
			local name = string.sub(entry.Name, 1, 14)
			table.insert(lines, `{i}. {name}   {commas(entry.Value)}`)
		else
			table.insert(lines, `{i}. ---`)
		end
	end
	if not global then
		table.insert(lines, "(this server only)")
	end
	label.Text = table.concat(lines, "\n")
end

local function buildBoard()
	local part = Instance.new("Part")
	part.Name = "Leaderboard"
	part.Anchored = true
	part.Size = Vector3.new(16, 10, 1)
	part.CFrame = CFrame.new(BOARD_POSITION)
	part.Color = Color3.fromRGB(28, 30, 40)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = workspace

	for _, side in { -1, 1 } do
		local leg = Instance.new("Part")
		leg.Name = "LeaderboardLeg"
		leg.Anchored = true
		leg.Size = Vector3.new(1, BOARD_POSITION.Y - 5, 1)
		leg.CFrame = CFrame.new(BOARD_POSITION.X + side * 6, (BOARD_POSITION.Y - 5) / 2, BOARD_POSITION.Z)
		leg.Color = Color3.fromRGB(70, 70, 82)
		leg.Material = Enum.Material.Metal
		leg.Parent = workspace
	end

	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front -- faces the spawn (-Z)
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.Parent = part

	local heading = Instance.new("TextLabel")
	heading.BackgroundTransparency = 1
	heading.Size = UDim2.new(1, 0, 0, 60)
	heading.Font = Enum.Font.GothamBlack
	heading.TextSize = 44
	heading.TextColor3 = Color3.fromRGB(255, 190, 50)
	heading.Text = "LEADERBOARDS"
	heading.Parent = surface

	for i, board in boards do
		local column = Instance.new("Frame")
		column.BackgroundTransparency = 1
		column.Position = UDim2.new((i - 1) / #boards, 0, 0, 66)
		column.Size = UDim2.new(1 / #boards, 0, 1, -72)
		column.Parent = surface

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Size = UDim2.new(1, 0, 0, 36)
		title.Font = Enum.Font.GothamBold
		title.TextSize = 28
		title.TextColor3 = Color3.new(1, 1, 1)
		title.Text = board.Title
		title.Parent = column

		local list = Instance.new("TextLabel")
		list.BackgroundTransparency = 1
		list.Position = UDim2.fromOffset(0, 40)
		list.Size = UDim2.new(1, 0, 1, -40)
		list.Font = Enum.Font.GothamBold
		list.TextSize = 24
		list.TextColor3 = Color3.fromRGB(220, 225, 235)
		list.TextXAlignment = Enum.TextXAlignment.Center
		list.TextYAlignment = Enum.TextYAlignment.Top
		list.Text = "Loading..."
		list.Parent = column
		textLabels[board.Key] = list
	end
end

function LeaderboardService.Init(dataService)
	DataService = dataService
	buildBoard()

	task.spawn(function()
		task.wait(5)
		while true do
			publish()
			for _, board in boards do
				local list, global = fetch(board)
				render(board, list, global)
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return LeaderboardService