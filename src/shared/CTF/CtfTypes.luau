--!strict
--[[
	Capture the Flag types — server owns score / flag authority.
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
	position: Vector3?,
}

export type CtfSnapshot = {
	phase: RoundPhase,
	scoreA: number,
	scoreB: number,
	timeLeft: number,
	roundId: number,
	flags: { FlagSnapshot },
	queuedUserIds: { number },
	winner: TeamId?,
	rematchVotes: number,
}

local CtfTypes = {}

return CtfTypes
