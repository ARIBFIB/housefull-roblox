--!nonstrict
-- Sfx (change22): game ke sounds ek jagah. "Sound effects OFF" (Settings) ko maanta hai.
-- Abhi sab ek hi click sound ko alag pitch par bajate hain. Apne IDs yahan daal sakte ho ("" = sound band).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

-- change4: asli sounds shared/SoundIds.luau se (khali ho to neeche wala click sound chalta hai)
local SoundIds = {}
do
	local shared = ReplicatedStorage:WaitForChild("Shared", 10)
	local module = shared and shared:WaitForChild("SoundIds", 10)
	if module then
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" then
			SoundIds = result
		end
	end
end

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
	-- change8
	Toggle = { id = CLICK, volume = 0.3, pitch = 1.35 },
	Tab = { id = CLICK, volume = 0.3, pitch = 1.15 },
	Open = { id = CLICK, volume = 0.25, pitch = 1.4 },
	Close = { id = CLICK, volume = 0.25, pitch = 0.9 },
	-- change5: animation sounds
	LevelUp = { id = CLICK, volume = 0.55, pitch = 1.2 },
	Pop = { id = CLICK, volume = 0.3, pitch = 1.5 },
	Whoosh = { id = CLICK, volume = 0.2, pitch = 0.5 },
	Thud = { id = CLICK, volume = 0.3, pitch = 0.45 },
	-- change56: character move sounds (asli sound baad me SoundIds se)
	Slide = { id = CLICK, volume = 0.25, pitch = 0.55 },
	Crouch = { id = CLICK, volume = 0.18, pitch = 0.8 },
	Step = { id = CLICK, volume = 0.12, pitch = 0.9 },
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
	local custom = SoundIds[name]
	sound.SoundId = if custom then custom.Id else def.id
	local userVolume = Players.LocalPlayer:GetAttribute("SfxVolume") -- Settings slider (0..1)
	sound.Volume = ((custom and custom.Volume) or def.volume) * (if type(userVolume) == "number" then userVolume else 1)
	sound.PlaybackSpeed = ((custom and custom.Pitch) or def.pitch) * (1 + (pitchBoost or 0))
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

return Sfx