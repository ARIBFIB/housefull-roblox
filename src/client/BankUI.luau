--!nonstrict
-- BankUI (change25): "Bank" panel. Sab numbers server se aate hain; client sirf dikhata aur request bhejta hai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Bank = require(ReplicatedStorage.Shared.Bank)

local BankUI = {}

local DARK = Color3.fromRGB(20, 20, 20)
local KIND_TEXT = {
	Deposit = "Deposit",
	Withdraw = "Withdraw",
	Loan = "Loan taken",
	Repay = "Repayment",
	Auto = "Auto-repay",
	Interest = "Interest",
	Chore = "Bank chore",
	Done = "Loan finished",
}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function fmt(n: number): string
	local s = tostring(math.floor(n or 0))
	local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (r:gsub("^,", ""))
end

local function formatTime(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 86400 then
		return `{sec // 86400}d {(sec % 86400) // 3600}h`
	elseif sec >= 3600 then
		return `{sec // 3600}h {(sec % 3600) // 60}m`
	elseif sec >= 60 then
		return `{sec // 60}m {sec % 60}s`
	end
	return `{sec}s`
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.Font = font or Theme.Font.Bold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Parent = parent
	return l
end

local function column(parent, padding)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, padding or 6)
	layout.Parent = parent
	return layout
end

local function card(parent, order)
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.BackgroundColor3 = Theme.Colors.PanelAlt
	f.Parent = parent
	corner(f, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = f
	column(f, 6)
	return f
end

local function button(parent, text, size)
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Theme.Font.Bold
	b.TextSize = 14
	b.TextColor3 = DARK
	b.Size = size
	b.Parent = parent
	corner(b, 8)
	return b
end

-- Disabled = Active false (click nahi chalta) + grey
local function setEnabled(btn, enabled: boolean, color: Color3)
	btn.Active = enabled
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = enabled and color or Theme.Colors.Neutral
	btn.TextTransparency = enabled and 0 or 0.45
end

local function row(parent, height, order)
	local f = Instance.new("Frame")
	f.LayoutOrder = order or 0
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, height)
	f.Parent = parent
	return f
end

local function horizontal(frame, padding)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, padding or 8)
	layout.Parent = frame
end

function BankUI.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("BankState")
	local requestRemote = remotes:WaitForChild("BankRequest")
	local actionRemote = remotes:WaitForChild("BankAction")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HousefullBank"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- MenuBar is button ko apni bar me le jayega
	local toggle = Instance.new("TextButton")
	toggle.Text = "Bank"
	toggle.Font = Theme.Font.Bold
	toggle.TextSize = 14
	toggle.TextColor3 = DARK
	toggle.BackgroundColor3 = Color3.fromRGB(110, 200, 255)
	toggle.Size = UDim2.fromOffset(110, 40)
	toggle.Parent = gui
	corner(toggle, 8)

	local panel = Instance.new("Frame")
	panel.Name = "BankPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(440, 560)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.Visible = false
	panel.Parent = gui
	corner(panel, Theme.Radius)

	local title = label(panel, "Bank", 22, Theme.Colors.Text, Theme.Font.Black)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(0.4, 0, 0, 30)
	title.AutomaticSize = Enum.AutomaticSize.None

	local coinsLabel = label(panel, "Wallet: 0", 16, Theme.Colors.Accent)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
	coinsLabel.Position = UDim2.new(1, -60, 0, 14)
	coinsLabel.Size = UDim2.new(0.5, 0, 0, 24)
	coinsLabel.AutomaticSize = Enum.AutomaticSize.None
	coinsLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(32, 32)
	close.Text = "X"
	close.Font = Theme.Font.Bold
	close.TextSize = 16
	close.TextColor3 = DARK
	close.BackgroundColor3 = Theme.Colors.Bad
	close.Parent = panel
	corner(close, 8)

	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.Position = UDim2.fromOffset(12, 54)
	content.Size = UDim2.new(1, -24, 1, -66)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 4
	content.CanvasSize = UDim2.new()
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.Parent = panel
	column(content, 8)

	-- ---------- Card 1: account ----------
	local account = card(content, 1)
	local balanceLabel = label(account, "Bank balance: 0", 24, Theme.Colors.Accent, Theme.Font.Black)
	label(account, "Coins in the bank are safe. Rebirth never takes them.", 12, Theme.Colors.Muted, Theme.Font.Regular)

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, 0, 0, 40)
	input.BackgroundColor3 = Theme.Colors.Panel
	input.TextColor3 = Theme.Colors.Text
	input.PlaceholderText = "Amount (or type: all)"
	input.PlaceholderColor3 = Theme.Colors.Muted
	input.Text = ""
	input.ClearTextOnFocus = false
	input.Font = Theme.Font.Bold
	input.TextSize = 16
	input.LayoutOrder = 3
	input.Parent = account
	corner(input, 8)

	local actions = row(account, 44, 4)
	horizontal(actions, 8)
	local depositBtn = button(actions, "Deposit", UDim2.new(0.5, -4, 1, 0))
	local withdrawBtn = button(actions, "Withdraw", UDim2.new(0.5, -4, 1, 0))

	local reasonLabel = label(account, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	reasonLabel.LayoutOrder = 5
	local interestLabel = label(account, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	interestLabel.LayoutOrder = 6

	-- ---------- Card 2: loans ----------
	local loans = card(content, 2)
	label(loans, "Loans", 18, Theme.Colors.Text, Theme.Font.Black)
	label(loans, `Flat {math.floor(Bank.FeePercent * 100 + 0.5)}% fee. No compound interest, no hidden penalties.`, 12, Theme.Colors.Muted, Theme.Font.Regular)

	local repLabel = label(loans, "", 13, Theme.Colors.Text)
	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(1, 0, 0, 8)
	barBack.BackgroundColor3 = Theme.Colors.Panel
	barBack.Parent = loans
	corner(barBack, 4)
	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Theme.Colors.Accent
	barFill.Parent = barBack
	corner(barFill, 4)
	label(loans, "Reputation grows +1 when you repay a loan on time, and with your house level.", 12, Theme.Colors.Muted, Theme.Font.Regular)

	-- Tiers (jab loan nahi hai)
	local tiersBox = Instance.new("Frame")
	tiersBox.BackgroundTransparency = 1
	tiersBox.Size = UDim2.new(1, 0, 0, 0)
	tiersBox.AutomaticSize = Enum.AutomaticSize.Y
	tiersBox.Parent = loans
	column(tiersBox, 6)

	local tierRows = {}
	for i, tier in Bank.Tiers do
		local r = Instance.new("Frame")
		r.LayoutOrder = i
		r.Size = UDim2.new(1, 0, 0, 62)
		r.BackgroundColor3 = Theme.Colors.Panel
		r.Parent = tiersBox
		corner(r, 8)

		local name = label(r, tier.Name, 15, Theme.Colors.Text)
		name.Position = UDim2.fromOffset(10, 6)
		name.Size = UDim2.new(1, -112, 0, 20)
		name.AutomaticSize = Enum.AutomaticSize.None

		local info = label(r, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
		info.Position = UDim2.fromOffset(10, 26)
		info.Size = UDim2.new(1, -112, 0, 32)
		info.AutomaticSize = Enum.AutomaticSize.None

		local borrowBtn = button(r, "Borrow", UDim2.fromOffset(92, 42))
		borrowBtn.AnchorPoint = Vector2.new(1, 0.5)
		borrowBtn.Position = UDim2.new(1, -8, 0.5, 0)
		borrowBtn.Activated:Connect(function()
			actionRemote:FireServer("Borrow", tier.Id)
		end)
		tierRows[tier.Id] = { info = info, button = borrowBtn }
	end

	-- Active loan (jab loan hai)
	local loanBox = Instance.new("Frame")
	loanBox.BackgroundTransparency = 1
	loanBox.Size = UDim2.new(1, 0, 0, 0)
	loanBox.AutomaticSize = Enum.AutomaticSize.Y
	loanBox.Visible = false
	loanBox.Parent = loans
	column(loanBox, 6)

	local owedLabel = label(loanBox, "", 18, Theme.Colors.Accent, Theme.Font.Black)
	owedLabel.LayoutOrder = 1
	local dueLabel = label(loanBox, "", 12, Theme.Colors.Muted, Theme.Font.Regular)
	dueLabel.LayoutOrder = 2

	local repayRow = row(loanBox, 44, 3)
	horizontal(repayRow, 6)
	local repay100 = button(repayRow, "Repay 100", UDim2.new(0.3, -4, 1, 0))
	local repay500 = button(repayRow, "Repay 500", UDim2.new(0.3, -4, 1, 0))
	local repayAll = button(repayRow, "Repay All", UDim2.new(0.4, -4, 1, 0))

	local autoBtn = button(loanBox, "", UDim2.new(1, 0, 0, 40))
	autoBtn.LayoutOrder = 4
	local autoNote = label(loanBox, `Auto-repay sends {math.floor(Bank.AutoShare * 100 + 0.5)}% of the coins you earn to your loan. Early repayment is always allowed.`, 12, Theme.Colors.Muted, Theme.Font.Regular)
	autoNote.LayoutOrder = 5

	-- ---------- Card 3: chore ----------
	local choreCard = card(content, 3)
	label(choreCard, "Bank chore", 18, Theme.Colors.Text, Theme.Font.Black)
	label(choreCard, "Low on coins? Help out at the bank for a small safe reward. There is always a way to earn.", 12, Theme.Colors.Muted, Theme.Font.Regular)
	local choreBtn = button(choreCard, "", UDim2.new(1, 0, 0, 42))

	-- ---------- Card 4: history ----------
	local historyCard = card(content, 4)
	label(historyCard, "History (last 30)", 18, Theme.Colors.Text, Theme.Font.Black)
	local emptyHistory = label(historyCard, "Nothing yet.", 12, Theme.Colors.Muted, Theme.Font.Regular)
	local historyLabels = {}
	for i = 1, Bank.HistoryMax do
		local l = label(historyCard, "", 12, Theme.Colors.Text, Theme.Font.Regular)
		l.LayoutOrder = i + 10
		l.Visible = false
		historyLabels[i] = l
	end

	-- ---------- State ----------
	local state = nil
	local offset = 0 -- server os.time() - client os.time()
	local busyUntil = 0

	local function currentCoins(): number
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		return coins and coins.Value or 0
	end

	local function serverNow(): number
		return os.time() + offset
	end

	-- Input ko "all" ya number me badlo (nil = galat)
	local function readInput()
		local text = string.lower((string.gsub(input.Text, "%s", "")))
		if text == "" then
			return nil, "Type an amount, or 'all'."
		end
		if text == "all" then
			return "all", nil
		end
		local n = tonumber(text)
		if not n or n ~= n or n < 1 or n ~= math.floor(n) or n > 1000000000 then
			return nil, "Enter a whole number, like 100."
		end
		return n, nil
	end

	local function send(action, arg)
		if os.clock() < busyUntil then
			return
		end
		busyUntil = os.clock() + 0.3
		actionRemote:FireServer(action, arg)
	end

	local function updateTimers()
		if not state then
			return
		end
		local t = serverNow()

		local left = (state.ChoreReady or 0) - t
		if left > 0 then
			choreBtn.Text = `Next chore in {formatTime(left)}`
			setEnabled(choreBtn, false, Theme.Colors.Good)
		else
			choreBtn.Text = `Do a chore  +{Bank.ChoreReward} coins`
			setEnabled(choreBtn, true, Theme.Colors.Good)
		end

		local il = (state.NextInterest or 0) - t
		local rate = string.format("%g", Bank.InterestRate * 100)
		if state.Balance < 1 then
			interestLabel.Text = `Daily interest: {rate}% of your balance (max {Bank.InterestMax}). Deposit some coins to earn it.`
		elseif il > 0 then
			interestLabel.Text = `Daily interest: {rate}% (max {Bank.InterestMax}). Next payout in {formatTime(il)}.`
		else
			interestLabel.Text = "Daily interest is ready! Reopen the bank to collect it."
		end

		if state.Loan then
			local dl = state.Loan.Due - t
			if dl > 0 then
				dueLabel.Text = `Repay within {formatTime(dl)} to earn +1 reputation.`
			else
				dueLabel.Text = "Past the on-time window. No penalty, you just won't earn reputation for this one."
			end
		end
	end

	local function render()
		local coins = currentCoins()
		coinsLabel.Text = `Wallet: {fmt(coins)}`
		local s = state
		if not s then
			return
		end

		balanceLabel.Text = `Bank balance: {fmt(s.Balance)}`

		-- Deposit / Withdraw + reason text
		local amount, inputReason = readInput()
		local reasons = {}
		local canDeposit, canWithdraw = false, false
		if not amount then
			table.insert(reasons, inputReason)
		else
			if coins < 1 then
				table.insert(reasons, "Deposit: you have no coins in your wallet.")
			elseif amount ~= "all" and amount > coins then
				table.insert(reasons, `Deposit: you only have {fmt(coins)} coins.`)
			elseif s.Balance >= Bank.MaxBalance then
				table.insert(reasons, "Deposit: the bank is full.")
			else
				canDeposit = true
			end
			if s.Balance < 1 then
				table.insert(reasons, "Withdraw: your bank balance is empty.")
			elseif amount ~= "all" and amount > s.Balance then
				table.insert(reasons, `Withdraw: you only have {fmt(s.Balance)} in the bank.`)
			else
				canWithdraw = true
			end
		end
		setEnabled(depositBtn, canDeposit, Theme.Colors.Good)
		setEnabled(withdrawBtn, canWithdraw, Theme.Colors.Accent)
		reasonLabel.Text = table.concat(reasons, "\n")

		-- Reputation + next tier progress
		local nextTier = nil
		for _, tier in Bank.Tiers do
			if tier.Rep > s.Rep then
				nextTier = tier
				break
			end
		end
		if nextTier then
			repLabel.Text = `Reputation {s.Rep} / {nextTier.Rep} for {nextTier.Name}`
			TweenService:Create(barFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(s.Rep / nextTier.Rep, 0, 1), 1) }):Play()
		else
			repLabel.Text = `Reputation {s.Rep}: all loan tiers unlocked!`
			TweenService:Create(barFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(1, 1) }):Play()
		end

		-- Loan area
		local loan = s.Loan
		tiersBox.Visible = loan == nil
		loanBox.Visible = loan ~= nil

		if loan then
			local tier = Bank.ById[loan.Tier]
			owedLabel.Text = `You owe {fmt(loan.Owed)}  ({tier and tier.Name or "Loan"})`
			setEnabled(repay100, coins >= 1, Theme.Colors.Good)
			setEnabled(repay500, coins >= 1, Theme.Colors.Good)
			setEnabled(repayAll, coins >= 1, Theme.Colors.Accent)
			repayAll.Text = coins >= loan.Owed and `Repay All ({fmt(loan.Owed)})` or "Repay All I Can"
			autoBtn.Text = s.Auto and "Auto-repay: ON (tap to turn off)" or "Auto-repay: OFF (tap to turn on)"
			setEnabled(autoBtn, true, s.Auto and Theme.Colors.Good or Theme.Colors.Neutral)
			autoBtn.TextTransparency = 0
		else
			for _, tier in Bank.Tiers do
				local r = tierRows[tier.Id]
				local owed = Bank.Owed(tier)
				local line = `Get {fmt(tier.Amount)} now, repay {fmt(owed)} (fee {fmt(Bank.Fee(tier.Amount))}).`
				if s.Rep >= tier.Rep then
					r.info.Text = line
					setEnabled(r.button, true, Theme.Colors.Good)
					r.button.Text = "Borrow"
				else
					r.info.Text = `{line}\nLocked: needs reputation {tier.Rep} (you have {s.Rep}).`
					setEnabled(r.button, false, Theme.Colors.Good)
					r.button.Text = "Locked"
				end
			end
		end

		-- History (newest upar)
		local history = s.History or {}
		local count = #history
		emptyHistory.Visible = count == 0
		local now = serverNow()
		for i = 1, Bank.HistoryMax do
			local l = historyLabels[i]
			local entry = history[count - i + 1]
			if entry then
				local kind = KIND_TEXT[entry.K] or tostring(entry.K)
				local amountText = entry.A and entry.A > 0 and `  {fmt(entry.A)}` or ""
				local ago = formatTime(math.max(0, now - (entry.T or now)))
				l.Text = `{kind}{amountText}   ({ago} ago)`
				l.Visible = true
			else
				l.Visible = false
			end
		end

		updateTimers()
	end

	-- ---------- Wiring ----------
	depositBtn.Activated:Connect(function()
		local amount = readInput()
		if amount then
			send("Deposit", amount)
		end
	end)
	withdrawBtn.Activated:Connect(function()
		local amount = readInput()
		if amount then
			send("Withdraw", amount)
		end
	end)
	repay100.Activated:Connect(function()
		send("Repay", 100)
	end)
	repay500.Activated:Connect(function()
		send("Repay", 500)
	end)
	repayAll.Activated:Connect(function()
		send("Repay", "all")
	end)
	autoBtn.Activated:Connect(function()
		send("Auto")
	end)
	choreBtn.Activated:Connect(function()
		send("Chore")
	end)

	input:GetPropertyChangedSignal("Text"):Connect(render)

	stateRemote.OnClientEvent:Connect(function(newState)
		if type(newState) ~= "table" or type(newState.Balance) ~= "number" then
			return
		end
		state = newState
		offset = (tonumber(newState.ServerTime) or os.time()) - os.time()
		render()
	end)

	task.spawn(function()
		local stats = player:WaitForChild("leaderstats")
		local coins = stats:WaitForChild("Coins")
		coins.Changed:Connect(render)
		render()
	end)

	-- Panel khula ho to timers har second
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible then
				updateTimers()
			end
		end
	end)

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			requestRemote:FireServer()
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	requestRemote:FireServer()
end

return BankUI