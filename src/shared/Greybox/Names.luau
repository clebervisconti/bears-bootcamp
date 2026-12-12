--!strict
--[[
	Stable Workspace instance names for the greybox campus.
	Hub / CTF / Paintball workers should bind to these — do not rename casually.
	See docs/GREYBOX.md (map) and docs/GREYBOX_BINDINGS.md (gameplay binds).
]]

local Names = {
	Root = "Campus",

	Folders = {
		Ground = "Ground",
		School = "School",
		Court = "Court",
		Courtyard = "Courtyard",
		MissionHub = "MissionHub",
		CTF = "CTF",
		Cover = "Cover",
		Spawns = "Spawns",
		BaseA = "Base_A",
		BaseB = "Base_B",
		Props = "Props", -- decorative only; Hub/CTF do not bind here
	},

	Ground = {
		Playfield = "Ground_Playfield",
		Perimeter = "Ground_Perimeter",
	},

	School = {
		MainBlock = "School_MainBlock", -- footprint / lobby floor (playable interior)
		UpperFloor = "School_UpperFloor",
		WingEast = "School_WingEast",
		WingWest = "School_WingWest",
		Entrance = "School_Entrance", -- canopy; Hub mission touch pad
		AccentTower = "School_AccentTower",
		WindowStrip = "School_WindowStrip", -- suffix _1..n (horizontal)
		-- Façade likeness (decorative; Hub/CTF do not bind these)
		FacadeWall = "School_FacadeWall", -- courtyard-facing white shell
		FacadeGlass = "School_FacadeGlass", -- ground-floor dark glass band
		FeaturePanel = "School_FeaturePanel", -- bold red geometric accent (not a logo)
		RoofParapet = "School_RoofParapet",
		RoofGarden = "School_RoofGarden", -- suffix _1..n
		Mullion = "School_Mullion", -- suffix _1..n vertical window bars
	},

	Court = {
		FloorA = "Court_A_Floor",
		FloorB = "Court_B_Floor",
		CoverA = "Court_A_Cover",
		CoverB = "Court_B_Cover",
	},

	Courtyard = {
		Pad = "Courtyard_Pad",
		MidFight = "Courtyard_MidFight",
		PlayStrip = "Courtyard_PlayStrip",
	},

	MissionHub = {
		WelcomeBoard = "Hub_WelcomeBoard",
		MissionSlot1 = "Hub_MissionSlot_1",
		MissionSlot2 = "Hub_MissionSlot_2",
		ProgressionPad = "Hub_ProgressionPad",
		BindAttachment = "HubBind", -- Attachment under each hub volume
	},

	CTF = {
		FlagStandA = "FlagStand_A",
		FlagStandB = "FlagStand_B",
		FlagAnchor = "FlagAnchor", -- Attachment on each stand
		BaseFloorA = "Base_A_Floor",
		BaseFloorB = "Base_B_Floor",
		FlagA = "Flag_A",
		FlagB = "Flag_B",
		-- Gameplay-only pads (created by BindToGreybox if campus map omits them)
		QueuePad = "CtfQueuePad",
		RematchPad = "RematchPad",
	},

	Spawns = {
		-- SpawnLocation instances: Spawn_A_1 .. Spawn_A_4 / Spawn_B_1 .. Spawn_B_4
		PrefixA = "Spawn_A_",
		PrefixB = "Spawn_B_",
		CountPerTeam = 4,
	},

	Cover = {
		-- Cover blocks: Cover_Mid_1..n, Cover_A_1..n, Cover_B_1..n
		MidPrefix = "Cover_Mid_",
		BaseAPrefix = "Cover_A_",
		BaseBPrefix = "Cover_B_",
	},

	Attributes = {
		GreyboxBuilt = "GreyboxBuilt",
		TeamId = "TeamId", -- "A" | "B" on bases / stands / spawns
		Role = "GreyboxRole", -- e.g. FlagStand, MissionSlot, Cover
	},
}

return Names
