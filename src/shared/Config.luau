--!strict
--[[
	Bears Bootcamp identity. Night school defense is the playable loop.
	Numbers live in Defense/Balance.

	Mode picks the loop (ADR-005). The committed default is "campanha", the
	chapter campaign (Act 1 "A Escola"), so live servers launch Act 1 (E14-S2).
	"defesa" is the school defense game, unchanged, until the E14-S3 cleanup.
	In Studio only, a Workspace attribute GameMode ("defesa" or "campanha")
	overrides this for a playtest without editing the committed default; live
	servers ignore it (see Campaign/Mode.luau and docs/campanha-progress.md).
]]

export type GameMode = "defesa" | "campanha"

local Config = {
	Mode = "campanha" :: GameMode,
	ProductName = "Bears Bootcamp",
	DefaultLocale = "pt",
	SupportedLocales = { "pt", "en" },

	Colors = {
		SchoolRed = Color3.fromRGB(196, 30, 58),
		SchoolWhite = Color3.fromRGB(245, 245, 245),
		SchoolBlack = Color3.fromRGB(28, 28, 28),
		TeamB = Color3.fromRGB(40, 90, 180),
		MissionGlow = Color3.fromRGB(255, 214, 70),
		NightGround = Color3.fromRGB(54, 58, 64),
		Courtyard = Color3.fromRGB(72, 76, 82),
		Glass = Color3.fromRGB(20, 24, 32),
		Lamp = Color3.fromRGB(255, 196, 120),
		ZombieShirt = Color3.fromRGB(86, 96, 78),
		ZombieSkin = Color3.fromRGB(168, 176, 150),
		Scar = Color3.fromRGB(196, 30, 58),
	},
}

return Config
