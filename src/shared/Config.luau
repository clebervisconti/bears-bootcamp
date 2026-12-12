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
		-- Fun battlefield accents (playground vibe; not school trademarks)
		PlayOrange = Color3.fromRGB(232, 118, 40),
		CourtBlue = Color3.fromRGB(48, 118, 186),
		MissionGlow = Color3.fromRGB(255, 214, 70),
		HubPad = Color3.fromRGB(236, 236, 240),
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
		CountdownSeconds = 4,
		FlagReturnSeconds = 18,
		RespawnSeconds = 3.5, -- snappier re-entry for ~11yo action feel
		-- Brief immunity after respawn so base camping is less oppressive
		SpawnProtectionSeconds = 4.5,
		FlagPickupRadius = 10,
		CaptureRadius = 14,
		-- Studio / dad+son: allow thin lobbies; ideal party is 2–4 per side
		-- No CTF bots in MVP — solo queue is practice / pad check; real fun needs a friend
		AllowThinLobbyStart = true,
		MinPlayersToStart = 1,
		RematchVoteSeconds = 30,
		FlagBillboardStuds = 6,
	},

	Paintball = {
		ToolName = "PaintballBlaster",
		MaxHealth = 100,
		Damage = 25, -- paint tag HP chunks (4 hits)
		FireRate = 0.28, -- snappier paint for action feel
		Range = 120,
		ProjectileSpeed = 180,
		FriendlyFire = false,
		PaintDuration = 2.2,
		HitMarkerSeconds = 0.35,
	},

	Hub = {
		MissionSlots = 2, -- MVP: 1–2 short missions
		-- Progression hook: missions completed → tier bumps (cosmetics later)
		TierEveryMissions = 1,
		-- Prevent instant multi-complete when pads overlap (e.g. welcome board inside courtyard)
		ObjectiveCooldownSeconds = 1.4,
	},

	Greybox = {
		-- When named map parts are missing, spawn minimal test pads under Workspace.Greybox
		CreateTestPadsIfMissing = true,
	},
}

return Config
