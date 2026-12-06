<#
 change17.ps1 - Housefull : Module 9 - Social (visit houses + likes)
 Run from the project folder:
   .\change17.ps1

 What it does (no backups are made):
   1. src/server/Services/SocialService.luau - visit another player's house, go home, like houses
                                               (server validated, cooldowns, daily like limits)
   2. src/client/SocialUI.luau               - "Visit" button + player list with Visit / Like buttons
   3. A floating "Likes: N" tag above every house (updates live)
   4. Wires both into Main.server / Main.client, version 0.17.0

 Rules (kid-safe, hard to farm):
   - You can like another player's house once per day (UTC), never your own.
   - Liking gives YOU a small reward, only for the first 5 likes each day. The receiver gets the like count.
   - Visiting only teleports you next to their plot; nothing can be changed on someone else's plot.
 Safe to run twice.
#>

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
Set-Location $Root

function Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $full = Join-Path $Root $RelPath
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content.TrimStart("`r","`n").Replace("`r`n","`n"), $Utf8NoBom)
    Ok "Wrote: $RelPath"
}

function Add-BeforePrint([string]$RelPath, [string]$Marker, [string]$Block) {
    $full = Join-Path $Root $RelPath
    if (-not (Test-Path $full)) { Warn "Missing: $RelPath (skipped)"; return }
    $text = [System.IO.File]::ReadAllText($full)
    if ($text.Contains($Marker)) { Info "Already wired: $RelPath"; return }
    $nl = "`n"
    if ($text.Contains("`r`n")) { $nl = "`r`n" }
    $blockText = ($Block.Trim("`r","`n") -replace "`r?`n", $nl) + $nl + $nl
    $m = [regex]::Match($text, '(?m)^print\(')
    if ($m.Success) {
        $text = $text.Insert($m.Index, $blockText)
    } else {
        $text = $text.TrimEnd() + $nl + $nl + $blockText
    }
    [System.IO.File]::WriteAllText($full, $text, $Utf8NoBom)
    Ok "Wired: $RelPath"
}

# ---------------------------------------------------------------
Info "Step 1/4: SocialService.luau"

Write-ProjectFile 'src/server/Services/SocialService.luau' @'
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
'@

# ---------------------------------------------------------------
Info "Step 2/4: SocialUI.luau"

Write-ProjectFile 'src/client/SocialUI.luau' @'
--!nonstrict
-- SocialUI: "Visit" button + list of players in the server with Visit and Like buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SocialUI = {}

local GOLD = Color3.fromRGB(255, 190, 50)
local GREEN = Color3.fromRGB(80, 200, 110)
local PINK = Color3.fromRGB(255, 120, 150)
local GREY = Color3.fromRGB(90, 90, 100)
local CARD = Color3.fromRGB(32, 34, 44)

local function corner(inst: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent: Instance, text: string, size: number, color: Color3, font: Enum.Font?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, color: Color3, size: number?)
	local b = Instance.new("TextButton")
	b.Text = text
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.TextSize = size or 14
	b.TextColor3 = Color3.fromRGB(20, 20, 20)
	b.Parent = parent
	corner(b, 8)
	return b
end

function SocialUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SocialState")
	local requestRemote = remotes:WaitForChild("SocialRequest")
	local visitRemote = remotes:WaitForChild("SocialVisit")
	local likeRemote = remotes:WaitForChild("SocialLike")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSocial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Visit", Color3.fromRGB(110, 210, 200))
	toggle.Position = UDim2.fromOffset(16, 230)
	toggle.Size = UDim2.fromOffset(110, 40)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 400)
	panel.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local baseScale = 1
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		baseScale = math.clamp(math.min(view.X / 480, view.Y / 440), 0.5, 1)
		scale.Scale = baseScale
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local title = label(panel, "Visit Houses", 22, Color3.new(1, 1, 1))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(240, 30)

	local mine = label(panel, "", 14, PINK)
	mine.Position = UDim2.fromOffset(16, 40)
	mine.Size = UDim2.fromOffset(240, 18)

	local home = button(panel, "Go Home", GREEN, 13)
	home.AnchorPoint = Vector2.new(1, 0)
	home.Position = UDim2.new(1, -54, 0, 14)
	home.Size = UDim2.fromOffset(90, 30)
	home.Activated:Connect(function()
		visitRemote:FireServer(0)
	end)

	local close = button(panel, "X", Color3.fromRGB(70, 70, 82), 16)
	close.TextColor3 = Color3.new(1, 1, 1)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(10, 68)
	list.Size = UDim2.new(1, -20, 1, -78)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local empty = label(list, "No other players here yet. Invite a friend!", 14, Color3.fromRGB(190, 190, 200), Enum.Font.Gotham)
	empty.Size = UDim2.new(1, 0, 0, 40)
	empty.TextWrapped = true
	empty.Visible = false

	local function render(state)
		mine.Text = `Your house: {state.MyLikes} likes`
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		empty.Visible = #state.Players == 0
		for i, info in state.Players do
			local row = Instance.new("Frame")
			row.LayoutOrder = i
			row.Size = UDim2.new(1, -8, 0, 58)
			row.BackgroundColor3 = CARD
			row.Parent = list
			corner(row, 10)

			local name = label(row, info.Name, 15, Color3.new(1, 1, 1))
			name.Position = UDim2.fromOffset(12, 8)
			name.Size = UDim2.new(1, -190, 0, 20)
			name.TextTruncate = Enum.TextTruncate.AtEnd

			local sub = label(row, `{info.House}  -  {info.Likes} likes`, 12, Color3.fromRGB(190, 190, 200), Enum.Font.Gotham)
			sub.Position = UDim2.fromOffset(12, 30)
			sub.Size = UDim2.new(1, -190, 0, 18)
			sub.TextTruncate = Enum.TextTruncate.AtEnd

			local like = button(row, if info.Liked then "Liked" else "Like", if info.Liked then GREY else PINK, 13)
			like.AnchorPoint = Vector2.new(1, 0.5)
			like.Position = UDim2.new(1, -10, 0.5, 0)
			like.Size = UDim2.fromOffset(70, 36)
			like.Active = not info.Liked
			like.Activated:Connect(function()
				likeRemote:FireServer(info.UserId)
			end)

			local visit = button(row, "Visit", GOLD, 13)
			visit.AnchorPoint = Vector2.new(1, 0.5)
			visit.Position = UDim2.new(1, -86, 0.5, 0)
			visit.Size = UDim2.fromOffset(70, 36)
			visit.Activated:Connect(function()
				visitRemote:FireServer(info.UserId)
			end)
		end
	end

	stateRemote.OnClientEvent:Connect(render)

	local open = false
	local function setOpen(value: boolean)
		open = value
		panel.Visible = value
		if value then
			requestRemote:FireServer()
			scale.Scale = baseScale * 0.85
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
			-- keep the list fresh while the menu is open (players join / leave)
			task.spawn(function()
				while open and gui.Parent do
					task.wait(6)
					if open then
						requestRemote:FireServer()
					end
				end
			end)
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not open)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
end

return SocialUI
'@

# ---------------------------------------------------------------
Info "Step 3/4: wire Main files"

Add-BeforePrint 'src/server/Main.server.luau' 'SocialService' @'
local SocialService = require(script.Parent.Services.SocialService)
SocialService.Init(DataService, PlotService) -- visit houses + likes
'@

Add-BeforePrint 'src/client/Main.client.luau' 'SocialUI' @'
local SocialUI = require(script.Parent.SocialUI)
SocialUI.Init()
'@

# ---------------------------------------------------------------
Info "Step 4/4: version"

$cfgPath = Join-Path $Root 'src/shared/Config.luau'
if (Test-Path $cfgPath) {
    $cfg = [System.IO.File]::ReadAllText($cfgPath)
    $newCfg = [regex]::Replace($cfg, 'Version = "[^"]*"', 'Version = "0.17.0"')
    if ($newCfg -ne $cfg) {
        [System.IO.File]::WriteAllText($cfgPath, $newCfg, $Utf8NoBom)
        Ok "Config.Version = 0.17.0"
    } else {
        Info "Version already 0.17.0"
    }
}

Write-Host ""
Ok "change17 done. Run rojo serve and press Play."
Write-Host "Test with 2+ players (Studio: Test > Clients and Servers > 2 players): Visit (top-left) > Visit / Like." -ForegroundColor Gray
Write-Host "Alone you will only see 'No other players here yet' and your own 'Likes: 0' tag above your house." -ForegroundColor Gray