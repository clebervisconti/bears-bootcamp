--!strict
--[[
	Stable names for the campaign map contract (scope §12.2, ADR-006).
	Builders apply these tags in code; logic only reads tags and attributes.
]]

local Names = {
	Root = "Campanha",
	Tags = {
		RestRoom = "SalaDescanso",
		RestDoor = "PortaDescanso",
		Marker = "Marco",
		ZombiePoint = "PontoZumbi",
		ItemPoint = "PontoItem",
		Objective = "Objetivo",
		Variant = "Variante",
		ExitZone = "ZonaSaida",
		Bed = "CaminhaResgate",
		RestSpawn = "SpawnDescanso",
	},
	Attr = {
		Chapter = "Capitulo",
		Final = "Final",
		Side = "Lado",
		Distance = "Distancia",
		Kind = "Tipo",
		Category = "Categoria",
		ObjectiveId = "ObjetivoId",
		Options = "Opcoes",
		Act = "Ato",
		Entrance = "Entrada",
		Area = "AreaAndavel",
	},
	-- Values of PontoZumbi.Tipo
	PointKinds = { "errante", "bando", "chefe", "onda" },
	-- Values of Objetivo.Tipo
	ObjectiveKinds = { "chegar", "pegar", "usar", "resistir" },
	-- Values of PontoItem.Categoria
	ItemKinds = { "cura", "arremesso", "municao" },
	-- Workspace attributes read only in Studio.
	Studio = {
		GameMode = "GameMode",
		PlaytestAuto = "PlaytestAuto",
		PlaytestDrive = "PlaytestDrive",
		Command = "CampanhaCmd",
		CommandResult = "CampanhaCmdResult",
		DebugDirector = "DebugDiretor",
		DebugMap = "DebugMapa",
	},
	-- Read anywhere (Studio or a published Place).
	ActIdAttr = "ActId",
	DebugBindable = "CampanhaDebug",
}

return Names
