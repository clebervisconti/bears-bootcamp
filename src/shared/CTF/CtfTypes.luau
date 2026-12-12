--!strict
--[[
	Capture the Flag type stubs — server will own score / flag authority.
]]

export type TeamId = "A" | "B"

export type FlagState = "Home" | "Carried" | "Dropped"

export type RoundPhase = "Waiting" | "Countdown" | "Active" | "RoundEnd"

export type CtfScore = {
	teamA: number,
	teamB: number,
}

export type FlagSnapshot = {
	teamId: TeamId,
	state: FlagState,
	carrierUserId: number?,
}

local CtfTypes = {}

return CtfTypes
