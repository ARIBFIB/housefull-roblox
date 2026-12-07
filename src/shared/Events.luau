--!nonstrict
-- Events (change32): limited-time events. Shared; SERVER bonus lagata hai, client sirf banner dikhata hai.
-- Sab UTC calendar se chalte hain (koi server state nahi), isliye har server par ek jaise hain.
--   Weekend : Saturday + Sunday (UTC), coins +25%
--   Winter  : 1 December - 5 January (UTC), winter furniture sale (Furniture.luau me Event = "Winter")

local Events = {}

Events.Order = { "Weekend", "Winter" }

Events.List = {
	Weekend = { Name = "Weekend Boost", Desc = "+25% coins all weekend!", Bonus = 0.25, Color = Color3.fromRGB(255, 190, 50) },
	Winter = { Name = "Winter Festival", Desc = "Limited winter furniture in the Shop!", Bonus = 0, Color = Color3.fromRGB(120, 200, 255) },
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
	end
	return 0
end

return Events