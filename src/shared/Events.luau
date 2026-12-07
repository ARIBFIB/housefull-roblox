--!nonstrict
-- Events (change32): limited-time events. Shared; SERVER bonus lagata hai, client sirf banner dikhata hai.
-- Sab UTC calendar se chalte hain (koi server state nahi), isliye har server par ek jaise hain.
--   Weekend : Saturday + Sunday (UTC), coins +25%
--   Winter  : 1 December - 5 January (UTC), winter furniture sale (Furniture.luau me Event = "Winter")

local Events = {}

Events.Order = { "Weekend", "Winter", "MarketDay", "MeteorNight" }

Events.List = {
	Weekend = { Name = "Weekend Boost", Desc = "+25% coins all weekend!", Bonus = 0.25, Color = Color3.fromRGB(255, 190, 50) },
	Winter = { Name = "Winter Festival", Desc = "Limited winter furniture in the Shop!", Bonus = 0, Color = Color3.fromRGB(120, 200, 255) },
	MarketDay = { Name = "Market Day", Desc = "Spice crates and crystal veins pay double!", Bonus = 0, Color = Color3.fromRGB(255, 150, 70) },
	MeteorNight = { Name = "Meteor Night", Desc = "Gem veins recharge 3x faster!", Bonus = 0, Color = Color3.fromRGB(190, 140, 255) },
}

local function nowTime(t: number?): number
	return t or os.time()
end

function Events.IsActive(id: string, t: number?): boolean
	local d = os.date("!*t", nowTime(t))
	if id == "Weekend" then
		return d.wday == 1 or d.wday == 7 -- Sunday = 1, Saturday = 7
	elseif id == "Winter" then
		return d.month == 12 or (d.month == 1 and d.day <= 5)
	elseif id == "MarketDay" then
		return d.wday == 4 -- Wednesday (UTC)
	elseif id == "MeteorNight" then
		return d.hour == 17 -- har roz 17:00-18:00 UTC
	end
	return false
end

-- Active events ka total coin bonus (multiplier me ADD hota hai)
function Events.Bonus(t: number?): number
	local total = 0
	for _, id in Events.Order do
		if Events.IsActive(id, t) then
			total += Events.List[id].Bonus
		end
	end
	return total
end

-- Event khatam hone me kitne seconds (0 agar active nahi)
function Events.SecondsLeft(id: string, t: number?): number
	local now = nowTime(t)
	if not Events.IsActive(id, now) then
		return 0
	end
	local d = os.date("!*t", now)
	if id == "Weekend" then
		local intoDay = d.hour * 3600 + d.min * 60 + d.sec
		local daysIncludingToday = if d.wday == 7 then 2 else 1
		return daysIncludingToday * 86400 - intoDay
	elseif id == "Winter" then
		local year = if d.month == 12 then d.year + 1 else d.year
		return math.max(0, os.time({ year = year, month = 1, day = 6, hour = 0, min = 0, sec = 0 }) - now)
	elseif id == "MarketDay" then
		return 86400 - (d.hour * 3600 + d.min * 60 + d.sec)
	elseif id == "MeteorNight" then
		return 18 * 3600 - (d.hour * 3600 + d.min * 60 + d.sec)
	end
	return 0
end

-- World nodes (WorldActivities): Market Day = coins x2, Meteor Night = Gem vein cooldown / 3
function Events.NodeCoinMult(t: number?): number
	return if Events.IsActive("MarketDay", t) then 2 else 1
end

function Events.NodeCooldownDiv(nodeKind: string, t: number?): number
	return if nodeKind == "Gem" and Events.IsActive("MeteorNight", t) then 3 else 1
end

return Events