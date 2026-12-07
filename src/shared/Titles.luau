--!nonstrict
-- Titles (change33): milestone badges. Shared; SERVER check karta hai, unlock save karta hai (data.Titles.Earned).
-- Title sar ke upar naam ke saath dikhta hai. Ek baar kamaya hua title hamesha rehta hai (rebirth par bhi).

local Progression = require(script.Parent.Progression)

local Titles = {}

local function count(t): number
	local n = 0
	if type(t) == "table" then
		for _ in t do
			n += 1
		end
	end
	return n
end

Titles.List = {
	{ Id = "Newcomer", Name = "Newcomer", Desc = "Welcome to Housefull!", Color = Color3.fromRGB(200, 205, 215), Check = function(_d) return true end },
	{ Id = "HardWorker", Name = "Hard Worker", Desc = "Finish 25 jobs", Color = Color3.fromRGB(120, 220, 160), Check = function(d) return (tonumber(d.JobsDone) or 0) >= 25 end },
	{ Id = "Decorator", Name = "Decorator", Desc = "Own 6 decor colors (walls + floors)", Color = Color3.fromRGB(110, 210, 210), Check = function(d) return count(d.Decor and d.Decor.Owned) >= 6 end },
	{ Id = "Popular", Name = "Popular", Desc = "Get 10 likes on your house", Color = Color3.fromRGB(255, 150, 190), Check = function(d) return d.Social ~= nil and (tonumber(d.Social.Likes) or 0) >= 10 end },
	{ Id = "Tycoon", Name = "Tycoon", Desc = "Hold 100,000 coins at once", Color = Color3.fromRGB(255, 210, 80), Check = function(d) return (tonumber(d.Coins) or 0) >= 100000 end },
	{ Id = "MansionOwner", Name = "Mansion Owner", Desc = "Upgrade your house to the top level", Color = Color3.fromRGB(240, 190, 60), Check = function(d) return (tonumber(d.HouseLevel) or 1) >= #Progression.Levels end },
	{ Id = "Mover", Name = "Mover", Desc = "Move to a new neighborhood (1 rebirth)", Color = Color3.fromRGB(255, 160, 120), Check = function(d) return (tonumber(d.Rebirths) or 0) >= 1 end },
	{ Id = "Globetrotter", Name = "Globetrotter", Desc = "Move 3 times (3 rebirths)", Color = Color3.fromRGB(180, 140, 255), Check = function(d) return (tonumber(d.Rebirths) or 0) >= 3 end },
}

Titles.ById = {}
for _, def in Titles.List do
	Titles.ById[def.Id] = def
end

return Titles