--!nonstrict
-- JobService: job stations, job lifecycle, progress checks and payouts. All checks run on the server.
-- The client only draws beacons and the job panel from what the server sends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local QuestEvents = require(script.Parent.QuestEvents)

local JobService = {}

local DataService
local remotes = {}
local active = {} -- [Player] = job state
local streak = {} -- [Player] = consecutive completed jobs this session
local lastEnd = {} -- [Player] = os.clock() when the last job ended
local stationPos = {} -- [jobId] = Vector3
local rng = Random.new()

local function getRoot(player: Player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function notify(player: Player, text: string)
	remotes.Notify:FireClient(player, text)
end

-- change32: job level (data.JobsDone se) aur uska pay bonus
local function jobLevel(player: Player): number
	local data = DataService.GetData(player)
	return Jobs.LevelFor(data and tonumber(data.JobsDone) or 0)
end

local function jobScale(player: Player, amount: number): number
	return math.floor(amount * Jobs.PayMult(jobLevel(player)) + 0.5)
end

local function bumpJobs(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	local before = jobLevel(player)
	data.JobsDone = math.min((tonumber(data.JobsDone) or 0) + 1, 1000000)
	local after = jobLevel(player)
	if after > before then
		notify(player, `Job level up! Level {after}: +{math.floor((Jobs.PayMult(after) - 1) * 100 + 0.5)}% job pay.`)
	end
end

local function clampToArea(x: number, z: number)
	local a = Config.CoinArea
	return math.clamp(x, a.MinX, a.MaxX), math.clamp(z, a.MinZ, a.MaxZ)
end

local function generateTargets(def, origin: Vector3)
	local area = Config.CoinArea
	local targets = {}
	for i = 1, def.Count do
		local pos = nil
		for _ = 1, 30 do
			local x, z
			if def.Mode == "Far" then
				x = rng:NextNumber(area.MinX, area.MaxX)
				z = rng:NextNumber(area.MinZ, area.MaxZ)
			else
				local angle = rng:NextNumber(0, math.pi * 2)
				local r = rng:NextNumber(10, def.Spread)
				x, z = clampToArea(origin.X + math.cos(angle) * r, origin.Z + math.sin(angle) * r)
			end
			local candidate = Vector3.new(x, 0, z)
			local ok = true
			if def.Mode == "Far" and (candidate - origin).Magnitude < def.MinDistance then
				ok = false
			end
			for _, other in targets do
				if (other.Position - candidate).Magnitude < 8 then
					ok = false
					break
				end
			end
			if ok then
				pos = candidate
				break
			end
		end
		if not pos then
			local fx, fz = clampToArea(origin.X + 12 * i, origin.Z + 12)
			pos = Vector3.new(fx, 0, fz)
		end
		table.insert(targets, { Id = i, Position = pos })
	end
	return targets
end

local function objectiveText(job): string
	return (job.Def.Objective:gsub("{collected}", tostring(job.Collected)):gsub("{total}", tostring(job.Total)))
end

local function sendUpdate(player: Player)
	local job = active[player]
	if not job then
		return
	end
	local targets = {}
	for _, t in job.Targets do
		table.insert(targets, { Id = t.Id, Position = t.Position })
	end
	remotes.JobUpdate:FireClient(player, {
		JobId = job.JobId,
		Title = job.Def.Name,
		Objective = objectiveText(job),
		EndsAt = job.EndsAt,
		Color = job.Def.Color,
		ShowDistance = job.Def.ShowDistance,
		Targets = targets,
	})
end

local function payout(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	local gained = DataService.AddCoins(player, amount)
	local root = getRoot(player)
	if root then
		remotes.CoinCollected:FireClient(player, gained, root.Position)
	end
end

-- Ends the job. Streak handling happens before calling this.
local function endJob(player: Player, message: string)
	if not active[player] then
		return
	end
	active[player] = nil
	lastEnd[player] = os.clock()
	remotes.JobUpdate:FireClient(player, nil)
	notify(player, message)
end

local function completeJob(player: Player, job)
	local def = job.Def
	local streakCount = streak[player] or 0
	local streakBonus = math.min(streakCount, Jobs.MaxStreak) * Jobs.StreakBonus
	local final = jobScale(player, def.CompleteReward or 0) + streakBonus
	payout(player, final)
	streak[player] = streakCount + 1
	QuestEvents.Fire(player, "Job", 1)

	local total = job.Earned + final
	local text = `{def.Name} complete! +{total} coins`
	if streakBonus > 0 then
		text = text .. ` (streak bonus +{streakBonus})`
	end
	endJob(player, text)
	bumpJobs(player)
end

local function startJob(player: Player, jobId: string)
	local def = Jobs.Defs[jobId]
	if not def or not stationPos[jobId] then
		return
	end
	if not DataService.GetData(player) then
		return
	end
	if active[player] then
		notify(player, "Finish or cancel your current job first.")
		return
	end
	if lastEnd[player] and os.clock() - lastEnd[player] < Jobs.Cooldown then
		return
	end

	local targets = generateTargets(def, stationPos[jobId])
	active[player] = {
		JobId = jobId,
		Def = def,
		Targets = targets,
		Total = #targets,
		Collected = 0,
		Earned = 0,
		EndsAt = workspace:GetServerTimeNow() + def.Time,
	}
	sendUpdate(player)
	notify(player, `{def.Name} started! You have {def.Time} seconds. (Job level {jobLevel(player)})`)
end

local function tick()
	local now = workspace:GetServerTimeNow()
	for player, job in active do
		if not player.Parent then
			active[player] = nil
		elseif now >= job.EndsAt then
			streak[player] = 0
			local text = `Time's up! {job.Def.Name} failed.`
			if job.Earned > 0 then
				text = text .. ` You still earned {job.Earned} coins.`
			end
			endJob(player, text)
		else
			local root = getRoot(player)
			if root then
				local changed = false
				for i = #job.Targets, 1, -1 do
					local target = job.Targets[i]
					local dx = root.Position.X - target.Position.X
					local dz = root.Position.Z - target.Position.Z
					if math.sqrt(dx * dx + dz * dz) <= job.Def.Radius then
						table.remove(job.Targets, i)
						job.Collected += 1
						changed = true
						local reward = job.Def.RewardPerTarget and jobScale(player, job.Def.RewardPerTarget)
						if reward then
							job.Earned += reward
							payout(player, reward)
						end
					end
				end
				if #job.Targets == 0 then
					completeJob(player, job)
				elseif changed then
					sendUpdate(player)
				end
			end
		end
	end
end

local function makePart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function addSignText(sign: Part, title: string, blurb: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = sign

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.fromScale(1, 0.6)
	titleLabel.TextScaled = true
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.Text = title
	titleLabel.Parent = gui

	local blurbLabel = Instance.new("TextLabel")
	blurbLabel.BackgroundTransparency = 1
	blurbLabel.Position = UDim2.fromScale(0, 0.6)
	blurbLabel.Size = UDim2.fromScale(1, 0.35)
	blurbLabel.TextScaled = true
	blurbLabel.Font = Enum.Font.Gotham
	blurbLabel.TextColor3 = Color3.fromRGB(220, 220, 230)
	blurbLabel.Text = blurb
	blurbLabel.Parent = gui
end

local function buildStation(parent: Instance, station)
	local model = Instance.new("Model")
	model.Name = station.JobId .. "Station"

	-- Built around the origin, then moved and turned to face the spawn
	local counter = makePart(model, "Counter", Vector3.new(7, 3, 3), CFrame.new(0, 0, 0), station.Color, Enum.Material.SmoothPlastic)
	model.PrimaryPart = counter
	makePart(model, "Top", Vector3.new(7.6, 0.4, 3.6), CFrame.new(0, 1.7, 0), Color3.fromRGB(235, 235, 240), Enum.Material.Marble)
	local sign = makePart(model, "Sign", Vector3.new(8, 3.2, 0.4), CFrame.new(0, 4.3, 0.6), Color3.fromRGB(35, 35, 45), Enum.Material.SmoothPlastic)
	addSignText(sign, station.Title, station.Blurb)
	makePart(model, "PostLeft", Vector3.new(0.4, 3, 0.4), CFrame.new(-3.8, 3.4, 0.6), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	makePart(model, "PostRight", Vector3.new(0.4, 3, 0.4), CFrame.new(3.8, 3.4, 0.6), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)

	local pad = makePart(model, "Pad", Vector3.new(0.2, 14, 14), CFrame.new(0, -1.4, -6) * CFrame.Angles(0, 0, math.pi / 2), station.Color, Enum.Material.Neon)
	pad.Shape = Enum.PartType.Cylinder
	pad.CanCollide = false
	pad.Transparency = 0.5

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = station.Action
	prompt.ObjectText = station.Title
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	prompt.Triggered:Connect(function(player)
		startJob(player, station.JobId)
	end)

	local base = station.Position
	model:PivotTo(CFrame.lookAt(Vector3.new(base.X, 1.5, base.Z), Vector3.new(0, 1.5, 0)))
	model.Parent = parent
end

function JobService.Init(dataService)
	DataService = dataService

	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in { "JobUpdate", "CancelJob" } do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	-- Remotes created by earlier modules (FurnitureService, CoinService)
	remotes.Notify = folder:WaitForChild("Notify")
	remotes.CoinCollected = folder:WaitForChild("CoinCollected")
	remotes.JobUpdate = folder.JobUpdate

	folder.CancelJob.OnServerEvent:Connect(function(player)
		if active[player] then
			streak[player] = 0
			endJob(player, "Job cancelled.")
		end
	end)

	local stations = Instance.new("Folder")
	stations.Name = "JobStations"
	stations.Parent = workspace
	for _, station in Jobs.Stations do
		stationPos[station.JobId] = station.Position
		buildStation(stations, station)
	end

	Players.PlayerRemoving:Connect(function(player)
		active[player] = nil
		streak[player] = nil
		lastEnd[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(0.2)
			tick()
		end
	end)
end

return JobService
