--!nonstrict
-- PlaceFX (change5): furniture ke liye animation (sirf is player ki screen par).
--   Naya furniture rakhne par: chhota se poora size (overshoot ke saath) + dhool ka gubaar
--   Pick up / Sell / Move par: furniture ka bhoot upar uthta, chhota hota aur ghaib hota hai
-- Join ke pehle 8 second (house restore) me pop nahi hota, taake saara ghar ek saath na uchhle.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PlaceFX = {}

local startClock = os.clock()
local ghosts = 0

local function reduced(): boolean
	return Players.LocalPlayer:GetAttribute("ReduceMotion") == true
end

local function isFurniture(inst: Instance): boolean
	return inst:IsA("Model")
		and inst:GetAttribute("Id") ~= nil
		and inst:GetAttribute("X") ~= nil
		and inst.Parent ~= nil
		and inst.Parent.Name == "Furniture"
end

local function easeOutBack(f: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (f - 1) ^ 3 + c1 * (f - 1) ^ 2
end

local function dust(model: Model)
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not root then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, -root.Size.Y / 2, 0)
	attachment.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(6, 10)
	emitter.SpreadAngle = Vector2.new(80, 80)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -4, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.4) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(230, 225, 215))
	emitter.Parent = attachment
	emitter:Emit(if UserInputService.TouchEnabled then 6 else 10)
	Debris:AddItem(attachment, 1.2)
end

local function popIn(model: Model)
	local scale0 = model:GetScale()
	pcall(function()
		model:ScaleTo(scale0 * 0.2)
	end)
	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not model.Parent then
			connection:Disconnect()
			return
		end
		local f = math.clamp((os.clock() - started) / 0.4, 0, 1)
		pcall(function()
			model:ScaleTo(scale0 * (0.2 + 0.8 * easeOutBack(f)))
		end)
		if f >= 1 then
			pcall(function()
				model:ScaleTo(scale0)
			end)
			connection:Disconnect()
		end
	end)
	dust(model)
end

local function ghost(inst: Model)
	if ghosts >= 6 then
		return
	end
	local camera = workspace.CurrentCamera
	if camera and (inst:GetPivot().Position - camera.CFrame.Position).Magnitude > 220 then
		return
	end
	local ok, clone = pcall(function()
		return inst:Clone()
	end)
	if not ok or not clone then
		return
	end
	ghosts += 1
	task.defer(function()
		for _, d in clone:GetDescendants() do
			if d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
				d:Destroy()
			end
		end
		clone.Parent = workspace
		local start = clone:GetPivot()
		local scale0 = clone:GetScale()
		local started = os.clock()
		local connection
		connection = RunService.RenderStepped:Connect(function()
			local f = math.clamp((os.clock() - started) / 0.3, 0, 1)
			local e = f * f
			pcall(function()
				clone:PivotTo(start * CFrame.new(0, 3 * e, 0))
				clone:ScaleTo(math.max(0.02, scale0 * (1 - 0.95 * e)))
			end)
			if f >= 1 then
				connection:Disconnect()
				clone:Destroy()
				ghosts -= 1
			end
		end)
	end)
end

function PlaceFX.Init()
	workspace.DescendantAdded:Connect(function(inst)
		if reduced() or os.clock() - startClock < 8 then
			return
		end
		if isFurniture(inst) then
			task.defer(function()
				if inst.Parent then
					popIn(inst)
				end
			end)
		end
	end)

	workspace.DescendantRemoving:Connect(function(inst)
		if reduced() then
			return
		end
		if isFurniture(inst) then
			ghost(inst)
		end
	end)
end

return PlaceFX
