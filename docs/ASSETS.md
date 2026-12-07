# Housefull assets (change58)

Saare bahari asset IDs `src/shared/Assets.luau` me. Khali Id = wo cheez band (game normal).

## Music / ambience
1. Apni audio chuno (Creator Store me "Audio" tab, ya apni banayi / licensed / CC0). Sirf wahi jo aapke use ke liye allowed ho.
2. Ya to Id seedha `Assets.Music.Park.Id = "123456"` me likho,
3. Ya file `assets/music/Park.mp3` (ambience: `assets/ambience/Rain.mp3`) rakho aur `$env:ROBLOX_API_KEY` set karke `.\tools\upload-audio.ps1 -UserId <id>` chalao. IDs khud likh jaate hain.

Music zone badalte hi crossfade hota hai. Settings ka "Music" toggle ab tab dikhta hai jab koi music Id bhara ho.
Ambience: Day / Night / Rain khud, baaki zone ke naam se. Ambience + 3D awaaz "Sound effects" ki setting maanti hain.

## Models (Creator Store)
`Assets.Models` me entry daalo: `{ Name = "OakTree", Id = "<assetId>", Zone = "Park", X = 20, Z = -15, Rot = 0, Scale = 1, Collide = false }`.
Server load karte waqt Script / Remote / Sound sab hata deta hai, 3+ Script wale model ko reject karta hai, 800 se zyada parts wale ko reject karta hai.
Phir bhi pehle model Studio me khud dekho (Toolbox me insert karke Scripts check karo). Sirf public / apne models LoadAsset se chalte hain.

## 3D awaaz
`Assets.Ambient3D` me `{ Name = "Fountain", Id = "<audioId>", Zone = "Park", X = 0, Z = 0, Y = 4, Volume = 0.5, Range = 70 }`.
