--!strict
--[[
	School roleplay mission stubs (solo-friendly hub loop).
]]

export type MissionId = string

export type MissionDef = {
	id: MissionId,
	titleKey: string,
	descriptionKey: string,
	estimatedSeconds: number,
	soloFriendly: boolean,
}

local MissionTypes = {}

local catalog: { MissionDef } = {
	{
		id = "welcome_tour",
		titleKey = "MissionStart",
		descriptionKey = "HubWelcome",
		estimatedSeconds = 90,
		soloFriendly = true,
	},
	{
		id = "courtyard_delivery",
		titleKey = "MissionStart",
		descriptionKey = "SoloFriendly",
		estimatedSeconds = 120,
		soloFriendly = true,
	},
}

MissionTypes.Catalog = catalog

function MissionTypes.get(id: MissionId): MissionDef?
	for _, mission in MissionTypes.Catalog do
		if mission.id == id then
			return mission
		end
	end
	return nil
end

return MissionTypes
