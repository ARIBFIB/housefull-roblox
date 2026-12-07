--!nonstrict
-- SkillUI (change9): "Skills" panel, ab UIKit design system se. Sab numbers server (SkillState) aur shared/Skills.luau se aate hain.
-- Rank progress bar, CostButton ("Need 1 more skill points (you have 0)"), aur reset ke liye Confirm popup.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Skills = require(ReplicatedStorage.Shared.Skills)
local UIKit = require(script.Parent.UIKit)

local SkillUI = {}

local ROW_HEIGHT = 78
local GAP = Theme.Space.S

function SkillUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SkillState")
	local buyRemote = remotes:WaitForChild("SkillBuy")
	local respecRemote = remotes:WaitForChild("SkillRespec")
	local requestRemote = remotes:WaitForChild("SkillRequest")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullSkills"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar gui ka pehla TextButton apni bar me le jayega
	local toggle = UIKit.Button(gui, { Name = "SkillsToggle", Text = "Skills", Variant = "Secondary" })

	local panel, content = UIKit.Panel(gui, {
		Name = "SkillPanel",
		Title = "Skills",
		Size = UDim2.fromOffset(440, 540),
	})

	local pointsLabel = UIKit.Text(panel, "Skill points: 0", "Currency", Theme.Colors.Accent)
	pointsLabel.AnchorPoint = Vector2.new(1, 0)
	pointsLabel.Position = UDim2.new(1, -52, 0, 14)
	pointsLabel.Size = UDim2.fromOffset(190, 24)
	pointsLabel.TextXAlignment = Enum.TextXAlignment.Right

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.new(1, 0, 1, -(Theme.Button.Height + GAP))
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = scroll

	local rows = {}
	local order = 0

	for _, branch in Skills.Branches do
		order += 1
		local header = UIKit.Text(scroll, `{branch.Name}  -  {branch.Desc}`, "Sub", branch.Color)
		header.LayoutOrder = order
		header.Size = UDim2.new(1, -8, 0, 24)

		for _, def in Skills.List do
			if def.Branch == branch.Id then
				order += 1
				local card = UIKit.Card(scroll, { Name = "Row_" .. def.Id, Height = ROW_HEIGHT, LayoutOrder = order })
				card.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)

				local name = UIKit.Text(card, def.Name, "Item")
				name.Position = UDim2.fromOffset(12, 6)
				name.Size = UDim2.new(1, -118, 0, 22)

				local desc = UIKit.Text(card, def.Desc, "Desc", Theme.Colors.Muted)
				desc.Position = UDim2.fromOffset(12, 28)
				desc.Size = UDim2.new(1, -118, 0, 16)

				local effect = UIKit.Text(card, "", "Sub", Theme.Colors.Success)
				effect.Position = UDim2.fromOffset(12, 46)
				effect.Size = UDim2.new(1, -118, 0, 16)

				local bar = UIKit.ProgressBar(card, { Height = 6, Color = branch.Color })
				bar.Frame.Position = UDim2.fromOffset(12, 66)
				bar.Frame.Size = UDim2.new(1, -118, 0, 6)

				local buy = UIKit.CostButton(card, {
					Name = "Learn",
					Label = "Learn",
					Variant = "Upgrade",
					Currency = "skill points",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(86, 54),
					OnClick = function()
						buyRemote:FireServer(def.Id)
					end,
				})

				rows[def.Id] = { card = card, name = name, effect = effect, bar = bar, buy = buy }
			end
		end
	end

	local ranks = {}
	local lastRanks = nil
	local points = 0
	local respecs = 0

	local respec = UIKit.Button(content, {
		Name = "Respec",
		Text = "Reset skills",
		Variant = "Danger",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0, Theme.Button.Height),
	})

	local function spentRanks(): number
		local total = 0
		for _, def in Skills.List do
			total += ranks[def.Id] or 0
		end
		return total
	end

	local function refresh()
		pointsLabel.Text = `Skill points: {points}`
		toggle.Text = if points > 0 then `Skills ({points})` else "Skills"
		for _, def in Skills.List do
			local r = rows[def.Id]
			local rank = ranks[def.Id] or 0
			r.name.Text = `{def.Name}  (Rank {rank}/{def.Max})`
			r.bar.Set(rank, def.Max, "")
			if rank >= def.Max then
				r.effect.Text = `Now: {Skills.Text(def, rank)}  (MAX)`
				UIKit.UpdateCost(r.buy, 0, points, true)
			else
				r.effect.Text = `{Skills.Text(def, rank)}  >>  {Skills.Text(def, rank + 1)}`
				UIKit.UpdateCost(r.buy, Skills.RankCost(rank + 1), points, false)
			end
		end
		if respecs == 0 then
			respec.Text = "Reset skills (free once)"
		else
			respec.Text = `Reset skills ({Skills.RespecGems} gems)`
		end
		if spentRanks() == 0 then
			UIKit.SetEnabled(respec, false, "No skills learned yet")
		else
			UIKit.SetEnabled(respec, true)
		end
	end

	local function flash(id)
		local r = rows[id]
		if not r then
			return
		end
		r.card.BackgroundColor3 = Theme.Colors.Success
		UIKit.Tween(r.card, { BackgroundColor3 = Theme.Colors.SurfaceAlt }, 0.6)
	end

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" or type(state.Ranks) ~= "table" then
			return
		end
		ranks = state.Ranks
		points = tonumber(state.Points) or 0
		respecs = tonumber(state.Respecs) or 0
		if lastRanks then
			for _, def in Skills.List do
				if (ranks[def.Id] or 0) > (lastRanks[def.Id] or 0) then
					flash(def.Id)
				end
			end
		end
		lastRanks = table.clone(ranks)
		refresh()
	end)

	-- Reset: purana "tap again" ki jagah Confirm popup
	respec.Activated:Connect(function()
		if respec:GetAttribute("Disabled") == true then
			return
		end
		local cost = if respecs == 0 then "It is free this time." else `It costs {Skills.RespecGems} gems.`
		UIKit.Confirm({
			Title = "Reset skills?",
			Body = `All skill ranks go back to points so you can spend them again. {cost}`,
			ConfirmText = "Reset",
			Variant = "Danger",
			OnConfirm = function()
				respecRemote:FireServer()
			end,
		})
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)

	refresh()
	requestRemote:FireServer()
end

return SkillUI
