--!nonstrict
-- Upgrades (change21): shared table. Server asli kaam karta hai, client sirf dikhata hai.

local Upgrades = {}

Upgrades.List = {
	{ Id = "Speed", Name = "Fast Shoes", Desc = "Run faster around the city.", Max = 5, Base = 200, Growth = 1.8 },
	{ Id = "Magnet", Name = "Coin Magnet", Desc = "Coins near you jump into your pocket.", Max = 5, Base = 300, Growth = 1.8 },
	{ Id = "Jar", Name = "Big Jar", Desc = "Your Income Jar holds more coins.", Max = 5, Base = 400, Growth = 1.8 },
	{ Id = "Bonus", Name = "Lucky Coins", Desc = "Every coin you earn is worth a bit more.", Max = 5, Base = 500, Growth = 1.8 },
}

Upgrades.ById = {}
for _, def in Upgrades.List do
	Upgrades.ById[def.Id] = def
end

Upgrades.BaseSpeed = 16

-- Cost to go from `level` to `level + 1`
function Upgrades.Cost(id: string, level: number): number
	local def = Upgrades.ById[id]
	return math.floor(def.Base * def.Growth ^ level + 0.5)
end

-- The number the game uses at this level
function Upgrades.Value(id: string, level: number): number
	if id == "Speed" then
		return Upgrades.BaseSpeed + 2 * level
	elseif id == "Magnet" then
		return 6 * level -- studs
	elseif id == "Jar" then
		return 0.5 * level -- extra hours
	elseif id == "Bonus" then
		return 0.05 * level -- added to the coin multiplier
	end
	return 0
end

-- Text for the UI
function Upgrades.Text(id: string, level: number): string
	if id == "Speed" then
		return `Speed {Upgrades.Value(id, level)}`
	elseif id == "Magnet" then
		return if level == 0 then "Off" else `Reach {Upgrades.Value(id, level)} studs`
	elseif id == "Jar" then
		return string.format("+%g hours", Upgrades.Value(id, level))
	elseif id == "Bonus" then
		return `+{math.floor(Upgrades.Value(id, level) * 100 + 0.5)}% coins`
	end
	return ""
end

return Upgrades