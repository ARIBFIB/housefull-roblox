--!nonstrict
-- Regions (change11): world ka nakshaa. Shared; SERVER aur client dono padhte hain.
-- Naya zone jodne ke 4 qadam: World.luau (zone + stars + npc), Unlocks.luau (unlock),
-- yahan Info + Region, WorldExpansion.luau (builder). Baaki systems ko chhedna nahi padta.

local Regions = {}

Regions.Hub = {
	Id = "Hub",
	Name = "Town Center",
	Desc = "Jobs, coins and the coin pad",
	Accent = Color3.fromRGB(150, 220, 170),
}

-- Region = zones ka group (Map me ek section). Tier badhta hai to goals bade hote hain.
Regions.List = {
	{
		Id = "Outskirts",
		Name = "Town Outskirts",
		Blurb = "Your first trips: trade, relax and build.",
		Accent = Color3.fromRGB(255, 190, 80),
		Tier = 1,
		Zones = { "Market", "Park", "Workshop" },
	},
	{
		Id = "Frontier",
		Name = "Southern Frontier",
		Blurb = "Pets, gear and skills for bigger goals.",
		Accent = Color3.fromRGB(190, 150, 255),
		Tier = 2,
		Zones = { "Meadow", "Forge" },
	},
}

-- Kind = zone ka kaam (layout isi hisaab se alag hai). Highlights = Map me dikhne wali cheezein.
Regions.Info = {
	Market = { Kind = "Trade", Accent = Color3.fromRGB(255, 190, 80), Highlights = { "Bank", "Upgrade Stall", "Clock Tower" } },
	Park = { Kind = "Relax", Accent = Color3.fromRGB(120, 210, 130), Highlights = { "Fountain Plaza", "Pond", "Hidden stars" } },
	Workshop = { Kind = "Production", Accent = Color3.fromRGB(240, 150, 70), Highlights = { "Facility Hall", "Giant Gear", "Warehouses" } },
	Meadow = { Kind = "Companions", Accent = Color3.fromRGB(255, 150, 190), Highlights = { "Pet Shop", "Fusion Pen", "Pet Trainer" } },
	Forge = { Kind = "Gear", Accent = Color3.fromRGB(150, 175, 255), Highlights = { "Gear Store", "Skill Academy", "Great Anvil" } },
}

Regions.ById = {}
Regions.ByZone = {}
for _, region in Regions.List do
	Regions.ById[region.Id] = region
	for _, zoneId in region.Zones do
		Regions.ByZone[zoneId] = region
	end
end

function Regions.OfZone(zoneId: string)
	return Regions.ByZone[zoneId]
end

function Regions.AccentOf(zoneId: string?): Color3
	local info = zoneId and Regions.Info[zoneId]
	return info and info.Accent or Regions.Hub.Accent
end

return Regions
