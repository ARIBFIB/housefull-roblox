--!nonstrict
-- BankService (change25): deposit, withdraw, loans, repay, auto-repay, interest, chore, history.
-- Data: data.Bank = { Balance, Loan = {Principal, Owed, Tier, Taken, Due}, History, Reputation, Repaid, Auto, LastInterest, LastChore }
-- Client kabhi amount ka hisaab nahi bhejta jo maan liya jaye: har cheez yahan validate hoti hai.
-- Rules: coins kabhi negative nahi, debt kuch block nahi karta, kuch cheena nahi jata.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bank = require(ReplicatedStorage.Shared.Bank)
local UnlockService = require(script.Parent.UnlockService)

local BankService = {}

local DataService
local remotes
local lastRequest = {} -- [Player] = os.clock() (spam guard)
local pushQueued = {} -- [Player] = true (throttled push)
local autoSum = {} -- [Player] = auto-repay total jo abhi toast me dikhana hai

local function clampInt(value, lo, hi)
	local n = tonumber(value) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		n = 0
	end
	return math.clamp(math.floor(n), lo, hi)
end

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

-- Data ko hamesha safe shape me rakhta hai (kharab/missing fields theek kar deta hai)
local function record(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return nil
	end
	if type(data.Bank) ~= "table" then
		data.Bank = {}
	end
	local b = data.Bank
	b.Balance = clampInt(b.Balance, 0, Bank.MaxBalance)
	b.Reputation = clampInt(b.Reputation, 0, 1000)
	b.Repaid = clampInt(b.Repaid, 0, 1000000)
	b.LastInterest = clampInt(b.LastInterest, 0, 4000000000)
	b.LastChore = clampInt(b.LastChore, 0, 4000000000)
	if type(b.Auto) ~= "boolean" then
		b.Auto = true
	end
	if type(b.History) ~= "table" then
		b.History = {}
	end
	if b.Loan ~= nil then
		local loan = b.Loan
		if type(loan) ~= "table" or not Bank.ById[loan.Tier] then
			b.Loan = nil
		else
			loan.Principal = clampInt(loan.Principal, 0, 1000000000)
			loan.Owed = clampInt(loan.Owed, 0, 1000000000)
			loan.Taken = clampInt(loan.Taken, 0, 4000000000)
			loan.Due = clampInt(loan.Due, 0, 4000000000)
			if loan.Owed <= 0 then
				b.Loan = nil
			end
		end
	end
	return b, data
end

local function addHistory(b, kind: string, amount: number)
	table.insert(b.History, { T = os.time(), K = kind, A = math.floor(amount) })
	while #b.History > Bank.HistoryMax do
		table.remove(b.History, 1)
	end
end

local function effectiveRep(b, data): number
	local house = clampInt(data.HouseLevel, 1, 1000)
	return b.Reputation + (house - 1)
end

-- Roz ek baar chhota interest (sirf tab jab state push ho)
local function applyInterest(player: Player, b)
	local now = os.time()
	if b.LastInterest == 0 then
		b.LastInterest = now
		return
	end
	if now - b.LastInterest < Bank.InterestEvery then
		return
	end
	b.LastInterest = now
	local pay = math.min(Bank.Interest(b.Balance), Bank.MaxBalance - b.Balance)
	if pay >= 1 then
		b.Balance += pay
		addHistory(b, "Interest", pay)
		notify(player, `Bank interest: +{pay} coins added to your balance.`)
	end
end

local function push(player: Player)
	local b, data = record(player)
	if not b then
		return
	end
	applyInterest(player, b)
	local loan = nil
	if b.Loan then
		loan = {
			Principal = b.Loan.Principal,
			Owed = b.Loan.Owed,
			Tier = b.Loan.Tier,
			Taken = b.Loan.Taken,
			Due = b.Loan.Due,
		}
	end
	local now = os.time()
	remotes.BankState:FireClient(player, {
		Balance = b.Balance,
		Rep = effectiveRep(b, data),
		Repaid = b.Repaid,
		Auto = b.Auto,
		Loan = loan,
		History = b.History,
		ServerTime = now,
		NextInterest = (b.LastInterest > 0 and b.LastInterest or now) + Bank.InterestEvery,
		ChoreReady = b.LastChore + Bank.ChoreCooldown,
	})
end

-- Auto-repay jaise jaldi jaldi aati hai: push + toast ek saath (throttled)
local function pushSoon(player: Player)
	if pushQueued[player] then
		return
	end
	pushQueued[player] = true
	task.delay(5, function()
		pushQueued[player] = nil
		if not player.Parent then
			return
		end
		local sum = autoSum[player]
		autoSum[player] = nil
		if sum and sum > 0 then
			notify(player, `Auto-repay: {sum} coins went to your loan.`)
		end
		push(player)
	end)
end

local function save(player: Player)
	task.spawn(DataService.Save, player) -- turant save, crash par transaction na jaye
end

-- Loan poora chuk gaya
local function finishLoan(player: Player, b)
	local loan = b.Loan
	local onTime = loan ~= nil and os.time() <= loan.Due
	b.Loan = nil
	b.Repaid += 1
	if onTime then
		b.Reputation = math.min(b.Reputation + 1, 1000)
		addHistory(b, "Done", 1)
		notify(player, "Loan repaid on time! Reputation +1.")
	else
		addHistory(b, "Done", 0)
		notify(player, "Loan repaid! Thank you. No penalty, you are all clear.")
	end
end

-- Kamaye hue coins ka hissa loan me (DataService.AddCoins ke wrap se bulaya jata hai)
local function autoRepay(player: Player, gained: number)
	local data = DataService.GetData(player)
	local b = data and data.Bank
	if type(b) ~= "table" or type(b.Loan) ~= "table" or b.Auto ~= true then
		return
	end
	local loan = b.Loan
	local owed = tonumber(loan.Owed) or 0
	local share = math.min(owed, math.floor(gained * Bank.AutoShare))
	if share < 1 or not DataService.TrySpend(player, share) then
		return
	end
	loan.Owed = owed - share
	autoSum[player] = (autoSum[player] or 0) + share

	local last = b.History[#b.History]
	if last and last.K == "Auto" and os.time() - last.T < 60 then
		last.A += share
		last.T = os.time()
	else
		addHistory(b, "Auto", share)
	end

	if loan.Owed <= 0 then
		finishLoan(player, b)
		save(player)
	end
	pushSoon(player)
end

-- "all" ya positive whole number; baaki sab reject
local function parseAmount(arg, allValue: number)
	if arg == "all" then
		return allValue
	end
	if type(arg) ~= "number" or arg ~= arg or arg == math.huge or arg == -math.huge then
		return nil
	end
	local n = math.floor(arg)
	if n < 1 or n > 1000000000 then
		return nil
	end
	return n
end

local function deposit(player: Player, b, arg)
	local coins = DataService.GetCoins(player)
	local room = Bank.MaxBalance - b.Balance
	local n = parseAmount(arg, math.min(coins, room))
	if not n then
		notify(player, "Enter a valid amount.")
		return
	end
	if coins < 1 then
		notify(player, "You have no coins to deposit.")
		return
	end
	if room < 1 or n > room then
		notify(player, "The bank is full. You can't deposit that much.")
		return
	end
	if n > coins then
		notify(player, `Not enough coins. You have {coins}.`)
		return
	end
	if not DataService.TrySpend(player, n) then
		notify(player, "Not enough coins.")
		return
	end
	b.Balance += n
	addHistory(b, "Deposit", n)
	notify(player, `Deposited +{n} coins to the bank.`)
	save(player)
end

local function withdraw(player: Player, b, arg)
	local n = parseAmount(arg, b.Balance)
	if not n then
		notify(player, "Enter a valid amount.")
		return
	end
	if b.Balance < 1 then
		notify(player, "Your bank balance is empty.")
		return
	end
	if n > b.Balance then
		notify(player, `Not enough in the bank. Balance: {b.Balance}.`)
		return
	end
	b.Balance -= n
	DataService.AddCoins(player, n, true) -- raw: apne hi coins, multiplier / auto-repay nahi
	addHistory(b, "Withdraw", n)
	notify(player, `Withdrew +{n} coins from the bank.`)
	save(player)
end

local function borrow(player: Player, b, data, tierId)
	local tier = type(tierId) == "string" and Bank.ById[tierId] or nil
	if not tier then
		return
	end
	if b.Loan then
		notify(player, "You already have a loan. Repay it first.")
		return
	end
	local rep = effectiveRep(b, data)
	if rep < tier.Rep then
		notify(player, `Not available yet: need Reputation {tier.Rep} (you have {rep}).`)
		return
	end
	local now = os.time()
	local owed = Bank.Owed(tier)
	b.Loan = { Principal = tier.Amount, Owed = owed, Tier = tier.Id, Taken = now, Due = now + Bank.LoanSeconds }
	DataService.AddCoins(player, tier.Amount, true)
	addHistory(b, "Loan", tier.Amount)
	notify(player, `Loan approved! +{tier.Amount} coins. You will repay {owed}.`)
	save(player)
end

local function repay(player: Player, b, arg)
	local loan = b.Loan
	if not loan then
		notify(player, "You have no loan to repay.")
		return
	end
	local coins = DataService.GetCoins(player)
	local n = parseAmount(arg, math.min(loan.Owed, coins))
	if not n then
		notify(player, "Enter a valid amount.")
		return
	end
	n = math.min(n, loan.Owed)
	if coins < 1 then
		notify(player, "You need some coins first. Try a bank chore!")
		return
	end
	if n > coins then
		notify(player, `You need {n - coins} more coins to repay that much.`)
		return
	end
	if not DataService.TrySpend(player, n) then
		notify(player, "Not enough coins.")
		return
	end
	loan.Owed -= n
	addHistory(b, "Repay", n)
	if loan.Owed <= 0 then
		finishLoan(player, b)
	else
		notify(player, `Repaid +{n}. Still owed: {loan.Owed}.`)
	end
	save(player)
end

local function chore(player: Player, b)
	local now = os.time()
	local left = b.LastChore + Bank.ChoreCooldown - now
	if left > 0 then
		notify(player, `Wait {left}s for the next bank chore.`)
		return
	end
	b.LastChore = now
	DataService.AddCoins(player, Bank.ChoreReward, true)
	addHistory(b, "Chore", Bank.ChoreReward)
	notify(player, `Bank chore done! +{Bank.ChoreReward} coins.`)
	save(player)
end

local function onAction(player: Player, action, arg)
	if type(action) ~= "string" or tooFast(player) then
		return
	end
	if not UnlockService.IsUnlocked(player, "Bank") then
		notify(player, "The Bank can't be used yet. Keep playing to unlock it!")
		return
	end
	local b, data = record(player)
	if not b then
		return
	end
	if action == "Deposit" then
		deposit(player, b, arg)
	elseif action == "Withdraw" then
		withdraw(player, b, arg)
	elseif action == "Borrow" then
		borrow(player, b, data, arg)
	elseif action == "Repay" then
		repay(player, b, arg)
	elseif action == "Auto" then
		b.Auto = not b.Auto
		notify(player, `Auto-repay is now {b.Auto and "ON" or "OFF"}.`)
		save(player)
	elseif action == "Chore" then
		chore(player, b)
	end
	push(player)
end

function BankService.Init(dataService)
	DataService = dataService
	remotes = ReplicatedStorage:WaitForChild("Remotes")

	for _, name in { "BankState", "BankRequest", "BankAction" } do
		if not remotes:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = remotes
		end
	end

	remotes.BankAction.OnServerEvent:Connect(onAction)
	remotes.BankRequest.OnServerEvent:Connect(function(player)
		if not tooFast(player) then
			push(player)
		end
	end)

	-- Earned coins (raw = false) ka hissa loan me: AddCoins ko wrap karte hain
	local baseAdd = DataService.AddCoins
	DataService.AddCoins = function(player, amount, raw)
		local gained = baseAdd(player, amount, raw)
		if not raw and type(gained) == "number" and gained > 0 then
			local ok, err = pcall(autoRepay, player, gained)
			if not ok then
				warn(`[BankService] auto-repay error: {err}`)
			end
		end
		return gained
	end

	DataService.OnLoaded(function(player)
		record(player)
		push(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		pushQueued[player] = nil
		autoSum[player] = nil
	end)
end

return BankService