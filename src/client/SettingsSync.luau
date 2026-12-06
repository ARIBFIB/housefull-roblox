--!nonstrict
-- SettingsSync (change24): Sound / Music settings server se lo, badalne par server ko bhejo (save hoti hain).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsSync = {}

local NAMES = { "SfxOff", "MusicOff" }

function SettingsSync.Init()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("SettingsState")
	local saveRemote = remotes:WaitForChild("SettingsSave")
	local requestRemote = remotes:WaitForChild("SettingsRequest")

	local applying = false
	local token = 0

	stateRemote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then
			return
		end
		applying = true
		for _, name in NAMES do
			player:SetAttribute(name, state[name] == true)
		end
		applying = false
	end)

	for _, name in NAMES do
		player:GetAttributeChangedSignal(name):Connect(function()
			if applying then
				return
			end
			token += 1
			local mine = token
			task.delay(1, function()
				if token == mine then
					saveRemote:FireServer({
						SfxOff = player:GetAttribute("SfxOff") == true,
						MusicOff = player:GetAttribute("MusicOff") == true,
					})
				end
			end)
		end)
	end

	requestRemote:FireServer()
end

return SettingsSync