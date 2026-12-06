--!nonstrict
-- HudService (change23): har player ka total coin multiplier attribute "TotalMultiplier" me rakhta hai.
-- (DataService.GetMultiplier me passes + boost + pets + upgrades sab add ho chuke hain.)

local Players = game:GetService("Players")

local HudService = {}

function HudService.Init(DataService)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				if DataService.GetData(player) then
					local ok, value = pcall(DataService.GetMultiplier, player)
					if ok and type(value) == "number" then
						value = math.floor(value * 100 + 0.5) / 100
						if player:GetAttribute("TotalMultiplier") ~= value then
							player:SetAttribute("TotalMultiplier", value)
						end
					end
				end
			end
			task.wait(2)
		end
	end)
end

return HudService