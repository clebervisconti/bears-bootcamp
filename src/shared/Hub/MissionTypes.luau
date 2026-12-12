--!strict
--[[
	School roleplay mission defs (solo-friendly hub loop).
	Objectives bind to Workspace.Campus names (see Shared.Greybox.Names).
]]

local GreyboxNames = require(script.Parent.Parent.Greybox.Names)

export type MissionId = string

export type ObjectiveKind = "TouchPad" | "CarryToPad"

export type MissionObjective = {
	id: string,
	kind: ObjectiveKind,
	padName: string,
	titleKey: string,
}

export type MissionDef = {
	id: MissionId,
	titleKey: string,
	descriptionKey: string,
	estimatedSeconds: number,
	soloFriendly: boolean,
	objectives: { MissionObjective },
	progressionPoints: number,
}

local MissionTypes = {}

local catalog: { MissionDef } = {
	{
		id = "welcome_tour",
		titleKey = "MissionWelcomeTitle",
		descriptionKey = "MissionWelcomeDesc",
		estimatedSeconds = 90,
		soloFriendly = true,
		progressionPoints = 1,
		objectives = {
			{
				id = "door",
				kind = "TouchPad",
				padName = GreyboxNames.School.Entrance,
				titleKey = "ObjVisitDoor",
			},
			{
				id = "court",
				kind = "TouchPad",
				padName = GreyboxNames.Court.FloorA,
				titleKey = "ObjVisitCourt",
			},
			{
				id = "courtyard",
				kind = "TouchPad",
				padName = GreyboxNames.Courtyard.Pad,
				titleKey = "ObjVisitCourtyard",
			},
		},
	},
	{
		id = "courtyard_delivery",
		titleKey = "MissionDeliveryTitle",
		descriptionKey = "MissionDeliveryDesc",
		estimatedSeconds = 120,
		soloFriendly = true,
		progressionPoints = 1,
		objectives = {
			{
				id = "pickup",
				kind = "TouchPad",
				padName = GreyboxNames.MissionHub.WelcomeBoard,
				titleKey = "ObjPickupPackage",
			},
			{
				id = "dropoff",
				kind = "CarryToPad",
				padName = GreyboxNames.Courtyard.Pad,
				titleKey = "ObjDeliverPackage",
			},
		},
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
