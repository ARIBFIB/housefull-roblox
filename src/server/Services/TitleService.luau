--!nonstrict
-- TitleService (change33): milestone titles. Data: data.Titles = { Earned = { [id] = true }, Selected = id }.
-- Server unlock check karta hai (join par + har 30 sec) aur sar ke upar "TitleTag" lagata hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Titles = require(ReplicatedStorage.Shared.Titles)

local TitleService = {}

local DataService
local remotes
local lastRequest = {}

local function notify(player: Player, text: string)
	if remotes and remotes:FindFirstChild("Notify") then
		remotes.Notify:FireClient(player, text)
	end
end

local function tooFast(player: Player): boolean
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.4 then
		return true
	end
	lastRequest[player] = now
	return false
end

local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil, nil
	end
	if type(data.Titles) ~= "table" then
		data.Titles = {}
	end
	local t = data.Titles
	if type(t.Earned) ~= "table" then
		t.Earned = {}
	end
	t.Earned.Newcomer = true
	if type(t.Selected) ~= "string" or not Titles.ById[t.Selected] or not t.Earned[t.Selected] then
		t.Selected = "Newcomer"
	end
	return t, data
end

local function push(player: Player)
	local t = record(player)
	if not t then
		return
	end
	remotes.TitleState:FireClient(player, { Earned = table.clone(t.Earned), Selected = t.Selected })
end

local function applyTag(player: Player)
	local t = record(player)
	if not t then
		return
	end
	local def = Titles.ById[t.Selected]
	player:SetAttribute("Title", def.Name)
	local character = player.Character
	local head = character and character:WaitForChild("Head", 5)
	if not head or not player.Parent then
		return
	end
	local old = head:FindFirstChild("TitleTag")
	if old then
		old:Destroy()
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "TitleTag"
	tag.Size = UDim2.fromOffset(180, 26)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 70
	tag.Parent = head

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = def.Color
	label.TextStrokeTransparency = 0.4
	label.Text = def.Name
	label.Parent = tag
end

-- Naye unlock dhundo; kitne naye mile wapas deta hai
local function evaluate(player: Player): number
	local t, data = record(player)
	if not t then
		return 0
	end
	local fresh = 0
	for _, def in Titles.List do
		if not t.Earned[def.Id] then
			local ok, result = pcall(def.Check, data)
			if ok and result then
				t.Earned[def.Id] = true
				fresh += 1
				notify(player, `New title unlocked: {def.Name}! Equip it in the Titles menu.`)
			end
		end
	end
	return fresh
end

local function onAction(player: Player, action, id)
	if tooFast(player) then
		return
	end
	if action == "State" then
		if evaluate(player) > 0 then
			task.spawn(DataService.Save, player)
		end
		push(player)
		return
	end
	if action == "Equip" and typeof(id) == "string" and Titles.ById[id] then
		local t = record(player)
		if not t or not t.Earned[id] then
			notify(player, "You cannot use that title yet.")
			return
		end
		t.Selected = id
		task.spawn(applyTag, player)
		push(player)
		task.spawn(DataService.Save, player)
	end
end

local function setup(player: Player)
	if evaluate(player) > 0 then
		task.spawn(DataService.Save, player)
	end
	task.spawn(applyTag, player)
	player.CharacterAdded:Connect(function()
		task.spawn(applyTag, player)
	end)
	push(player)
end

function TitleService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "TitleState", "TitleAction" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.TitleAction.OnServerEvent:Connect(onAction)
	DataService.OnLoaded(setup)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				if evaluate(player) > 0 then
					push(player)
					task.spawn(DataService.Save, player)
				end
			end
		end
	end)
end

return TitleService