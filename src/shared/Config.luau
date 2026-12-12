--!strict
--[[
	Bears Bootcamp — shared config stubs.
	Kid-safe action: school hub missions + CTF with paintball-style tools.
]]

local Config = {
	ProductName = "Bears Bootcamp",
	DefaultLocale = "pt", -- Portuguese first; English fallback in i18n
	SupportedLocales = { "pt", "en" },

	-- Visual identity: Alto de Pinheiros / Vila Leopoldina–inspired
	-- red / white / black details (inspired branding, not official).
	-- Massing reference: https://mbap-ampliacao.netlify.app — see docs/REFERENCE.md
	Colors = {
		SchoolRed = Color3.fromRGB(196, 30, 58),
		SchoolWhite = Color3.fromRGB(245, 245, 245),
		SchoolBlack = Color3.fromRGB(28, 28, 28),
		TeamA = Color3.fromRGB(196, 30, 58), -- Red Bears
		TeamB = Color3.fromRGB(40, 90, 180), -- Blue Bears
	},

	Teams = {
		MinPlayersPerTeam = 2,
		MaxPlayersPerTeam = 4,
		TeamCount = 2,
		Names = {
			A = "RedBears",
			B = "BlueBears",
		},
	},

	CTF = {
		ScoreToWin = 3,
		RoundSeconds = 600, -- longer sessions
		FlagReturnSeconds = 20,
		RespawnSeconds = 5,
	},

	Paintball = {
		ToolName = "PaintballBlaster",
		Damage = 25, -- paint tag HP chunks
		FireRate = 0.35,
		Range = 120,
		ProjectileSpeed = 180,
	},

	Hub = {
		MissionSlots = 2, -- MVP: 1–2 short missions
	},
}

return Config
