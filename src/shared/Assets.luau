--!nonstrict
-- Assets (change58): saare bahari asset IDs EK jagah (music, ambience, 3D awaaz, models, built-in textures).
-- Khali Id ("") = wo cheez band, game normal chalta hai. Koi ID banaya nahi gaya: apne Creator Store / upload kiye IDs yahan daalo,
-- ya tools\upload-audio.ps1 chalao (assets\music\<Zone>.mp3 ko upload karke IDs khud yahan likh deta hai).
-- Id sirf number ("123456") ya "rbxassetid://123456" dono chalta hai. Volume 0..1.
-- Zone Id: Hub (zone ke bahar), Market, Park, Workshop, Beach, Snow, Tech, Desert, Cave.

local Assets = {}

function Assets.Url(id): string
	if id == nil then
		return ""
	end
	local s = tostring(id)
	if s == "" or s == "0" then
		return ""
	end
	if s:find("rbxassetid://", 1, true) or s:find("rbxasset://", 1, true) then
		return s
	end
	if s:match("^%d+$") then
		return "rbxassetid://" .. s
	end
	return ""
end

Assets.Audio = {
	FadeSeconds = 2.5, -- zone badalne par music crossfade
	CheckSeconds = 2, -- raat / baarish check
	NightFrom = 19, -- raat is ghante se (Lighting.ClockTime)
	NightTo = 5.5,
}

-- Zone ke hisaab se background music. Default = jis zone ka track na ho (ya Hub).
Assets.Music = {
	Default = { Id = "", Volume = 0.25 },
	Market = { Id = "", Volume = 0.25 },
	Park = { Id = "", Volume = 0.25 },
	Workshop = { Id = "", Volume = 0.25 },
	Beach = { Id = "", Volume = 0.25 },
	Snow = { Id = "", Volume = 0.25 },
	Tech = { Id = "", Volume = 0.25 },
	Desert = { Id = "", Volume = 0.25 },
	Cave = { Id = "", Volume = 0.25 },
}

-- Loop hoti ambience (Sound effects ki setting maanti hai). Day / Night / Rain khud chalti hain, baaki zone ke naam se.
Assets.Ambience = {
	Day = { Id = "", Volume = 0.18 },
	Night = { Id = "", Volume = 0.22 },
	Rain = { Id = "", Volume = 0.3 },
	Park = { Id = "", Volume = 0.2 },
	Beach = { Id = "", Volume = 0.25 },
	Snow = { Id = "", Volume = 0.22 },
	Desert = { Id = "", Volume = 0.2 },
	Cave = { Id = "", Volume = 0.22 },
}

-- 3D awaaz (door se halki, paas se tez). X, Z = zone center se offset. Misaal:
-- { Name = "Fountain", Id = "", Zone = "Park", X = 0, Z = 0, Y = 4, Volume = 0.5, Range = 70 },
Assets.Ambient3D = {}

-- Creator Store models (server load karta hai, saare Script hata kar). Id khali = skip. Misaal:
-- { Name = "OakTree", Id = "", Zone = "Park", X = 20, Z = -15, Rot = 0, Scale = 1, Collide = false },
Assets.Models = {}

-- Engine ke apne textures (koi upload / ID nahi chahiye, hamesha maujood)
Assets.Textures = {
	Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	Smoke = "rbxasset://textures/particles/smoke_main.dds",
	Fire = "rbxasset://textures/particles/fire_main.dds",
}

-- Free models ki hifazat: Script / Remote / Sound hamesha hata diye jaate hain.
-- Model me itne se zyada Script mile to model suspicious maan kar poora reject.
Assets.Safety = {
	MaxParts = 800,
	RejectIfScripts = 3,
}

return Assets
