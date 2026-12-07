--!nonstrict
-- Unlocks (change27): kaun sa feature kab khulta hai. Dono sharten poori honi chahiye:
-- Minutes = kul playtime (minutes), House = kam az kam house level. Server decide karta hai, client sirf dikhata hai.
-- Order = progression ka order ("Next unlock" hint pehla locked feature dikhata hai).

local Unlocks = {}

-- Testing: true karo to sab features pehle se khule rahte hain
Unlocks.UnlockAll = false

-- Mushkil: purane players ko sab kuch pehle se mil jata hai (data me furniture / house level / rebirth ho)

Unlocks.List = {
	{ Id = "Quests", Name = "Daily Quests", Desc = "Three small goals every day.", Gui = "HousefullQuests", Minutes = 2, House = 1 },
	{ Id = "Spin", Name = "Daily Spin", Desc = "One free spin every day.", Gui = "HousefullSpin", Minutes = 3, House = 1 },
	{ Id = "Achievements", Name = "Trophies", Desc = "Earn trophies for big moments.", Gui = "HousefullAchievements", Minutes = 4, House = 1 },
	{ Id = "Upgrades", Name = "Upgrades", Desc = "Run faster, pull coins, earn more.", Gui = "HousefullUpgrades", Minutes = 6, House = 1 },
	{ Id = "Equipment", Name = "Gear", Desc = "Wear a tool, accessory and charm to earn more.", Gui = "HousefullEquipment", Minutes = 6, House = 1 },
	{ Id = "Decor", Name = "House Decor", Desc = "Paint your walls and floors.", Gui = "HousefullDecor", Minutes = 7, House = 1 },
	{ Id = "Social", Name = "Visit and Like", Desc = "Visit friends' houses and like them.", Gui = "HousefullSocial", Minutes = 8, House = 1 },
	{ Id = "Titles", Name = "Titles", Desc = "Earn badges and show them over your head.", Gui = "HousefullTitles", Minutes = 9, House = 1 },
	{ Id = "Bank", Name = "Bank", Desc = "Save coins safely and borrow when you need.", Gui = "HousefullBank", Minutes = 10, House = 2 },
	{ Id = "Facilities", Name = "Facilities", Desc = "Bakery, Workshop and Garden make coins for you.", Gui = "HousefullFacilities", Minutes = 12, House = 1 },
	{ Id = "Pets", Name = "Pets", Desc = "A little friend that boosts your coins.", Gui = "HousefullPets", Minutes = 15, House = 2 },
	{ Id = "ZoneMarket", Name = "Sunny Market", Desc = "A new area with a bank, stalls and a clock tower.", Gui = "HousefullWorld", Minutes = 18, House = 1 },
	{ Id = "Fusion", Name = "Pet Fusion", Desc = "Fuse spare pets into rarer ones.", Gui = "HousefullFusion", Minutes = 20, House = 2 },
	{ Id = "ZonePark", Name = "Lakeside Park", Desc = "A calm park with a pond and a fountain.", Minutes = 22, House = 2 },
	{ Id = "ZoneWorkshop", Name = "Workshop Row", Desc = "Machines, crates and a giant gear.", Minutes = 28, House = 3 },
	{ Id = "ZoneMeadow", Name = "Pet Meadow", Desc = "A green meadow with a pet shop and a fusion pen.", Minutes = 34, House = 3 },
	{ Id = "ZoneForge", Name = "Forge Hill", Desc = "A rocky hill with a gear store, a skill academy and a great anvil.", Minutes = 40, House = 4 },
	{ Id = "ZoneBeach", Name = "Beach Cove", Desc = "Sand, sea and a Pet Fusion Hut.", Minutes = 35, House = 3 },
	{ Id = "ZoneSnow", Name = "Snow Peak", Desc = "Gear Lodge, Skill Cabin and an ice rink.", Minutes = 45, House = 4 },
	{ Id = "ZoneTech", Name = "Neon District", Desc = "Mission Center, Decor Studio and Titles Hall.", Minutes = 60, House = 5 },
}

Unlocks.ById = {}
for _, def in Unlocks.List do
	Unlocks.ById[def.Id] = def
end

-- Kitne seconds baqi hain, aur house level kam hai ya nahi
function Unlocks.Remaining(def, playSeconds: number, houseLevel: number)
	local secs = math.max(0, math.ceil(def.Minutes * 60 - playSeconds))
	return secs, houseLevel < def.House
end

return Unlocks