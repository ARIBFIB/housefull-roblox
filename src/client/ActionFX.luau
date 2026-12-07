--!nonstrict
-- ActionFX (change2): kaam karne ki animation.
--   Resource node (Spice / Crystal / Gem): E dabate hi node dabta hai, kaam milne par chheente + haath ka "Work" pose + sound.
--     Node recharge ho raha ho to halka sa "nahi" jhatka.
--   Jobs: job shuru hone par haath aage, har progress (collected / delivered) par "Work" pose.
-- Sab sirf is player ki screen par. Gameplay, coins, data kuch nahi badalta. "ReduceMotion" par bahut halka rehta hai.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local World = require(ReplicatedStorage.Shared.World)
local CameraFX = require(script.Parent.CameraFX)
local CharacterAnim = require(script.Parent.CharacterAnim)
local RewardFX = require(script.Parent.RewardFX)
local Sfx = require(script.Parent.Sfx)

local ActionFX = {}

local player = Players.LocalPlayer
local baseSize = setmetatable({}, { __mode = "k" })
local running = setmetatable({}, { __mode = "k" })
local pending = nil -- { Part, Kind, At }

local function reduced(): boolean
	return player:GetAttribute("ReduceMotion") == true
end

local function nodeKind(part: Instance)
	if not part or not part:IsA("BasePart") or string.sub(part.Name, 1, 5) ~= "Node_" then
		return nil
	end
	local id = string.sub(part.Name, 6)
	for _, node in World.Nodes do
		if node.Id == id then
			return World.NodeKinds[node.Kind], node.Kind
		end
	end
	return nil
end

-- Node dabta hai aur wapas uchhalta hai (squash and stretch)
local function squash(part: BasePart, flatten: number)
	if reduced() then
		return
	end
	local base = baseSize[part]
	if not base then
		base = part.Size
		baseSize[part] = base
	end
	local old = running[part]
	if old then
		old:Cancel()
	end
	part.Size = base
	local down = TweenService:Create(part, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(base.X * (1 + flatten * 0.6), base.Y * (1 - flatten), base.Z * (1 + flatten * 0.6)),
	})
	running[part] = down
	down.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		local up = TweenService:Create(part, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = base })
		running[part] = up
		up:Play()
	end)
	down:Play()
end

local function chips(part: BasePart, color: Color3, count: number)
	if reduced() then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.45, 0.8)
	emitter.Speed = NumberRange.new(8, 14)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -32, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.5
	emitter.Parent = attachment
	emitter:Emit(if UserInputService.TouchEnabled then math.ceil(count * 0.6) else count)
	Debris:AddItem(attachment, 1.2)
end

local function onPromptTriggered(prompt: ProximityPrompt)
	local part = prompt.Parent
	local kind, kindId = nodeKind(part)
	if not kind then
		return
	end
	-- Foran feedback: node dabta hai. Kaam hua ya nahi, ye Notify se pata chalega.
	squash(part, 0.14)
	pending = { Part = part, Kind = kind, KindId = kindId, At = os.clock() }
end

local function onNotify(text)
	local p = pending
	if not p or type(text) ~= "string" or os.clock() - p.At > 1.5 then
		return
	end
	if not p.Part.Parent then
		pending = nil
		return
	end
	if string.find(text, "recharging", 1, true) then
		pending = nil
		Sfx.Play("Disabled")
		return
	end
	if string.find(text, p.Kind.Name, 1, true) then
		pending = nil
		CharacterAnim.Play("Work")
		squash(p.Part, 0.22)
		chips(p.Part, p.Kind.Color, if p.KindId == "Gem" then 22 else 14)
		Sfx.Play("Claim", if p.KindId == "Spice" then 0 else 0.1)
		if p.KindId == "Gem" then
			RewardFX.Play("Sparkle")
			CameraFX.Shake(0.12)
		elseif p.KindId == "Crystal" then
			CameraFX.Shake(0.06)
		end
	end
end

function ActionFX.Init()
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	task.spawn(function()
		local notify = remotes:WaitForChild("Notify", 15)
		if notify then
			notify.OnClientEvent:Connect(onNotify)
		end
	end)

	task.spawn(function()
		local jobUpdate = remotes:WaitForChild("JobUpdate", 15)
		if not jobUpdate then
			return
		end
		local lastJob = nil
		local lastObjective = nil
		jobUpdate.OnClientEvent:Connect(function(data)
			if type(data) ~= "table" then
				lastJob = nil
				lastObjective = nil
				return
			end
			if data.JobId ~= lastJob then
				lastJob = data.JobId
				lastObjective = data.Objective
				CharacterAnim.Play("Interact")
				Sfx.Play("Whoosh", 0.1)
			elseif data.Objective ~= lastObjective then
				lastObjective = data.Objective
				CharacterAnim.Play("Work")
				Sfx.Play("Pop")
			end
		end)
	end)
end

return ActionFX
