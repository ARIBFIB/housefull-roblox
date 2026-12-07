--!nonstrict
-- Regions (change11, change14 me theek kiya): world ka nakshaa. Shared; SERVER aur client dono padhte hain.
-- Naya zone jodna: World.luau (addZone + stars + npc + Props), Unlocks.luau (unlock), phir yahan Region + Info.
-- Jo zone yahan likha nahi hota wo Map me khud "More Areas" me aa jata hai (kuch gum nahi hota).

local World = require(script.Parent.World)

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
		Blurb = "Pets, gear and missions for bigger goals.",
		Accent = Color3.fromRGB(120, 200, 255),
		Tier = 2,
		Zones = { "Beach", "Snow", "Tech" },
	},
	{
		Id = "FarLands",
		Name = "Far Lands",
		Blurb = "Desert trade and deep crystal caves.",
		Accent = Color3.fromRGB(240, 170, 90),
		Tier = 3,
		Zones = { "Desert", "Cave" },
	},
}

-- Kind = zone ka kaam. Highlights = Map me dikhne wali cheezein.
Regions.Info = {
	Market = { Kind = "Trade", Accent = Color3.fromRGB(255, 190, 80), Highlights = { "Bank", "Upgrade Stall", "Clock Tower" } },
	Park = { Kind = "Relax", Accent = Color3.fromRGB(120, 210, 130), Highlights = { "Fountain Plaza", "Pond", "Hidden stars" } },
	Workshop = { Kind = "Production", Accent = Color3.fromRGB(240, 150, 70), Highlights = { "Facility Hall", "Giant Gear", "Warehouses" } },
	Beach = { Kind = "Coast", Accent = Color3.fromRGB(90, 200, 230), Highlights = { "Pet Fusion Hut", "Lucky Wheel", "Lighthouse" } },
	Snow = { Kind = "Gear", Accent = Color3.fromRGB(170, 215, 255), Highlights = { "Gear Lodge", "Skill Cabin", "Ice rink" } },
	Tech = { Kind = "Missions", Accent = Color3.fromRGB(200, 120, 255), Highlights = { "Mission Center", "Decor Studio", "Titles Hall" } },
	Desert = { Kind = "Bazaar", Accent = Color3.fromRGB(235, 185, 95), Highlights = { "Pet Market", "Spice crates", "Sun Pyramid" } },
	Cave = { Kind = "Mining", Accent = Color3.fromRGB(160, 110, 255), Highlights = { "Crystal Forge", "Crystal veins", "Rare gem vein" } },
}

-- Jo zone kisi region me nahi likha, use "More Areas" me daal do
do
	local listed = {}
	for _, region in Regions.List do
		for _, zoneId in region.Zones do
			listed[zoneId] = true
		end
	end
	local others = {}
	for _, zone in World.Zones do
		if not listed[zone.Id] then
			table.insert(others, zone.Id)
		end
	end
	if #others > 0 then
		table.insert(Regions.List, {
			Id = "Other",
			Name = "More Areas",
			Blurb = "New places that are not in a region yet.",
			Accent = Color3.fromRGB(190, 195, 210),
			Tier = 99,
			Zones = others,
		})
	end
end

Regions.ById = {}
Regions.ByZone = {}
for _, region in Regions.List do
	Regions.ById[region.Id] = region
	for _, zoneId in region.Zones do
		Regions.ByZone[zoneId] = region
	end
end

-- Region poora (har zone dekha + region ke sab stars): ek baar inaam, Tier badhta hai to inaam bhi
function Regions.RewardOf(region)
	return { Gems = World.RegionRewardGems * region.Tier, Coins = World.RegionRewardCoins * region.Tier }
end

function Regions.OfZone(zoneId: string)
	return Regions.ByZone[zoneId]
end

function Regions.AccentOf(zoneId: string?): Color3
	local info = zoneId and Regions.Info[zoneId]
	return info and info.Accent or Regions.Hub.Accent
end

return Regions
