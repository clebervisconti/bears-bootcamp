--!strict
--[[
	Which act a server builds (ADR-001). Published Places map PlaceId -> ActId;
	in Studio the Workspace attribute ActId picks one. Unknown values fall back
	to "ato1" with one warning.
]]

export type ActId = "ato1"

export type ActInfo = {
	id: ActId,
	builder: string,
	titleKey: string,
	lineKey: string,
	chapters: number,
}

local Acts = {}

Acts.Default = "ato1" :: ActId

Acts.List = {
	ato1 = {
		id = "ato1",
		builder = "Act1Builder",
		titleKey = "ActCardTitle1",
		lineKey = "ActCardLine1",
		chapters = 3,
	},
} :: { [string]: ActInfo }

-- Filled in phase 8 when the five Places exist.
Acts.PlaceToAct = {} :: { [number]: ActId }

-- Pure: returns the act and whether the input was unusable (caller warns).
function Acts.resolve(placeId: number?, attr: unknown): (ActId, boolean)
	if placeId and Acts.PlaceToAct[placeId] then
		return Acts.PlaceToAct[placeId], false
	end
	if typeof(attr) == "string" and Acts.List[attr] then
		return Acts.List[attr].id, false
	end
	return Acts.Default, attr ~= nil
end

return Acts
