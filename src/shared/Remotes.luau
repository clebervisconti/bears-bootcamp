--!strict
--[[
	RemoteEvent / RemoteFunction names under ReplicatedStorage.Remotes.
	Server creates them; clients WaitForChild.
]]

local Remotes = {
	Folder = "Remotes",

	-- CTF
	CtfState = "CtfState", -- server → all: round snapshot
	CtfRequestJoin = "CtfRequestJoin", -- client → server
	CtfRequestLeave = "CtfRequestLeave",
	CtfRequestRematch = "CtfRequestRematch",
	CtfToast = "CtfToast", -- server → client: i18n key + optional args

	-- Hub / missions
	HubState = "HubState", -- server → player: mission + progression snapshot
	HubStartMission = "HubStartMission", -- client → server: missionId
	HubCancelMission = "HubCancelMission",
	HubMissionEvent = "HubMissionEvent", -- server → player: progress / complete

	-- Paintball
	PaintballFire = "PaintballFire", -- client → server: origin, direction
	PaintballFx = "PaintballFx", -- server → nearby: visual paint splat
	PaintballStatus = "PaintballStatus", -- server → player: hp / tagged

	-- Locale
	LocaleChanged = "LocaleChanged", -- client → server attribute sync optional
}

return Remotes
