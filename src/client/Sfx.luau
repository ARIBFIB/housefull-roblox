--!nonstrict
-- Sfx (change22): game ke sounds ek jagah. "Sound effects OFF" (Settings) ko maanta hai.
-- Abhi sab ek hi click sound ko alag pitch par bajate hain. Apne IDs yahan daal sakte ho ("" = sound band).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Sfx = {}

local CLICK = "rbxassetid://6895079853"

local SOUNDS = {
	Coin = { id = CLICK, volume = 0.35, pitch = 1.25 },
	Reward = { id = CLICK, volume = 0.5, pitch = 1.6 },
	Error = { id = CLICK, volume = 0.4, pitch = 0.7 },
	-- change7: UI sounds. Apne asset IDs daalne ho to id = "rbxassetid://..." likho.
	Click = { id = CLICK, volume = 0.4, pitch = 1 },
	Hover = { id = CLICK, volume = 0.1, pitch = 1.6 },
	Confirm = { id = CLICK, volume = 0.45, pitch = 1.3 },
	Purchase = { id = CLICK, volume = 0.5, pitch = 1.45 },
	Claim = { id = CLICK, volume = 0.5, pitch = 1.7 },
	Unlock = { id = CLICK, volume = 0.5, pitch = 1.9 },
	Fail = { id = CLICK, volume = 0.35, pitch = 0.75 },
	Disabled = { id = CLICK, volume = 0.22, pitch = 0.6 },
}

-- pitchBoost: 0 = normal, 0.1 = 10% tez/unchi
function Sfx.Play(name: string, pitchBoost: number?)
	local def = SOUNDS[name]
	if not def or def.id == "" then
		return
	end
	if Players.LocalPlayer:GetAttribute("SfxOff") == true then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = def.id
	sound.Volume = def.volume
	sound.PlaybackSpeed = def.pitch * (1 + (pitchBoost or 0))
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

return Sfx