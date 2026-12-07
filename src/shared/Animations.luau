--!nonstrict
-- Animations (change5): poore animation system ki settings ek jagah.
-- Sab kuch client-side visual hai: gameplay, coins, data kuch nahi badalta.
-- Accessibility: Player attribute "ReduceMotion" = true ho to shake / zoom / flash / confetti / poses band ho jate hain.

local Animations = {}

-- Custom Roblox animation assets. Animation Editor me banao, publish karo, ID yahan daalo: "rbxassetid://123".
-- "" = built-in procedural pose chalega (koi asset nahi chahiye). ID daalte hi wahi track Action priority par chalega.
Animations.Ids = {
	Celebrate = "",
	Pickup = "",
	Interact = "",
	Wave = "",
}
Animations.TrackPriority = Enum.AnimationPriority.Action

Animations.Character = {
	BreathSpeed = 1.7, -- saans ki raftar
	BreathAmount = 0.02, -- radians
	LeanStart = 8, -- studs/s: isse tez chalne par thoda aage jhukta hai
	LeanFull = 28, -- is raftar par poora jhukaav
	LeanMax = 0.2, -- radians
	BankMax = 0.12, -- mudte waqt side jhukaav
	LandDip = 0.18, -- studs: girne ke baad body ka dhansna
}

-- Pose ki lambai (seconds)
Animations.Poses = {
	Celebrate = 1.6,
	Pickup = 0.32,
	Interact = 0.45,
	Wave = 1.5,
}

Animations.Camera = {
	SprintFov = 5, -- tez chalne par FOV itna badhta hai (degrees)
	ShakeMax = 0.45, -- studs (bahut halka)
}

Animations.World = {
	TreeSway = 0.05, -- radians
	GearSpeed = 0.4, -- rad/s
	CloudCount = 9,
	CloudSpeed = 3, -- studs/s
	NpcCullDistance = 140, -- isse door NPC animate nahi hote (performance)
}

Animations.Day = { Enabled = true, LengthSeconds = 1200, StartHour = 15 } -- 1 poora din = 20 min
Animations.Weather = { Enabled = true, FirstGap = 240, MinGap = 420, MaxGap = 900, MinLength = 60, MaxLength = 120 }

-- Notify text -> effect (pehla match jeet-ta hai). Pattern = Lua string pattern. Naya event = yahan sirf ek line.
Animations.Notify = {
	{ "Achievement unlocked", "Achievement" },
	{ "^Welcome to ", "Rebirth" },
	{ "House upgraded", "Upgrade" },
	{ "upgraded to", "Sparkle" },
	{ "^Bought ", "Purchase" },
	{ "unlocked", "Unlock" },
	{ "complete!", "Reward" },
	{ "^Secret found", "Reward" },
	{ "^Errand done", "Reward" },
	{ "^Bank chore done", "Reward" },
	{ "^Loan repaid", "Reward" },
	{ "^Fusion complete", "Sparkle" },
	{ "^Collected %+", "Reward" },
	{ "^Job level up", "Sparkle" },
}

-- change2: animation pass 2 (dust, work pose, regions, weather, equip visuals)
Animations.Ids.Work = "" -- Mining / chopping / job swing. "" = built-in pose
Animations.Poses.Work = 0.55

Animations.Dust = { Enabled = true, RunSpeed = 15, StepGap = 0.3, StepPuff = 1, JumpPuff = 4, LandPuff = 6, LandMin = 24 }
Animations.Region = { CullDistance = 220, LightDistance = 110, AreaFov = 3 } -- AreaFov: naye area me FOV itna failta hai (degrees)
Animations.Ambience = { SnowRate = 70, SandRate = 22, MoteRate = 16, SparkRate = 18 } -- zone ke hisaab se mausam (particles/sec)
Animations.Equip = { Visuals = true } -- false = gear character par nahi dikhega

Animations.Building = { Enabled = true, DoorAngle = 1.3, DoorHold = 1.4, RoofLift = 0.6, LightDistance = 110 } -- imarat: darwaza / chhat / raat ki roshni

-- change56: quality scaler (AnimQuality.luau)
Animations.Quality = { Phone = 0.65, LowFps = 38, MidFps = 50, Check = 2 } -- Phone = phone par starting quality; LowFps / MidFps = in FPS se neeche quality girti hai

-- change57: character v2 (CharacterMove.luau)
Animations.Character2 = {
	CrouchKey = Enum.KeyCode.C, -- pakdo = jhukna; daudte hue dabao = slide (Left Ctrl bhi chalta hai)
	CrouchMaxSpeed = 10, -- isse tez chalne par khada rehta hai
	SlideMinSpeed = 15, -- slide ke liye kam se kam raftar (studs/s)
	SlideTime = 0.7,
	SlideCooldown = 1.2,
	SlideFov = 3, -- slide par FOV kick (degrees)
	FidgetMin = 7, -- khade hone par idhar-udhar dekhne / angdai ke beech ka gap (seconds)
	FidgetMax = 14,
	LookYaw = 0.7, -- radians
	LookTime = 2.6,
	StretchTime = 1.8,
	PackageSize = Vector3.new(1.3, 1.1, 1.1),
	PackageOffset = CFrame.new(0, -0.15, -1.2),
	PackageColor = Color3.fromRGB(196, 148, 98),
}

return Animations
