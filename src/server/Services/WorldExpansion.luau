--!nonstrict
-- WorldExpansion (change11, change14 me saaf): zone builders ka hook + area tracking.
-- Naye zones ab data se bante hain (World.Props, change13). Agar kisi zone ko khaas code chahiye:
--   WorldExpansion.Builders[zoneId] = function(model, zone, kit) ... end
-- kit = { make, box, vcyl, billboard, addPrompt, openPanelFor, tree, stall, GY } (WorldService deta hai).
-- Attributes: Area = naam, AreaZone = zone Id ("" agar zone me nahi). Client (WorldUI) banner dikhata hai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.World)

local WorldExpansion = {}
WorldExpansion.Builders = {}

function WorldExpansion.UpdateArea(player: Player, pos: Vector3)
	local half = World.ZoneSize / 2
	local areaName = if pos.Z < 125 then "Town Center" else "Roads"
	local areaZone = ""
	for _, zone in World.Zones do
		if math.abs(pos.X - zone.X) <= half and math.abs(pos.Z - zone.Z) <= half then
			areaName = zone.Name
			areaZone = zone.Id
			break
		end
	end
	if player:GetAttribute("Area") ~= areaName then
		player:SetAttribute("AreaZone", areaZone)
		player:SetAttribute("Area", areaName)
	end
end

return WorldExpansion
