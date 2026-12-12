--!strict
--[[
	Bears Bootcamp — shared config.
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
		Paint = Color3.fromRGB(255, 105, 180), -- bright kid-safe paint
	},

	Teams = {
		MinPlayersPerTeam = 2,
		MaxPlayersPerTeam = 4,
		TeamCount = 2, -- MVP: two sides; soft-balance allows thin lobbies
		Names = {
			A = "RedBears",
			B = "BlueBears",
		},
	},

	CTF = {
		ScoreToWin = 3,
		RoundSeconds = 600, -- longer sessions
		CountdownSeconds = 5,
		FlagReturnSeconds = 20,
		RespawnSeconds = 5,
		-- Brief immunity after respawn so base camping is less oppressive
		SpawnProtectionSeconds = 3,
		FlagPickupRadius = 8,
		CaptureRadius = 12,
		-- Studio / dad+son: allow thin lobbies; ideal party is 2–4 per side
		AllowThinLobbyStart = true,
		MinPlayersToStart = 1,
		RematchVoteSeconds = 30,
	},

	Paintball = {
		ToolName = "PaintballBlaster",
		MaxHealth = 100,
		Damage = 25, -- paint tag HP chunks
		FireRate = 0.35,
		Range = 120,
		ProjectileSpeed = 180,
		FriendlyFire = false,
		PaintDuration = 2.5,
	},

	Hub = {
		MissionSlots = 2, -- MVP: 1–2 short missions
		-- Progression hook: missions completed → tier bumps (cosmetics later)
		TierEveryMissions = 1,
	},

	Greybox = {
		-- When named map parts are missing, spawn minimal test pads under Workspace.Greybox
		CreateTestPadsIfMissing = true,
	},
}

return Config
