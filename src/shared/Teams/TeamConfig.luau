--!strict
--[[
	Team size stub: 2–4 players per team (locked product decision).
	Public matchmaking with strangers is post-MVP; MVP can soft-balance.
]]

local Config = require(script.Parent.Parent.Config)

local TeamConfig = {}

export type TeamId = "A" | "B"

function TeamConfig.getMinPerTeam(): number
	return Config.Teams.MinPlayersPerTeam
end

function TeamConfig.getMaxPerTeam(): number
	return Config.Teams.MaxPlayersPerTeam
end

function TeamConfig.getTeamCount(): number
	return Config.Teams.TeamCount
end

function TeamConfig.getDisplayName(teamId: TeamId, locale: string?): string
	local i18n = require(script.Parent.Parent.i18n)
	local loc = (locale :: any) or i18n.getDefaultLocale()
	if teamId == "A" then
		return i18n.t("TeamRed", loc)
	end
	return i18n.t("TeamBlue", loc)
end

--[[
	Returns true when each side has between min and max players inclusive.
	Stub: real matchmaking / party fill comes later.
]]
function TeamConfig.isValidRoster(countA: number, countB: number): boolean
	local minP = TeamConfig.getMinPerTeam()
	local maxP = TeamConfig.getMaxPerTeam()
	-- Solo / early playtests: allow under-filled teams until matchmaking exists.
	if countA == 0 and countB == 0 then
		return false
	end
	if countA > maxP or countB > maxP then
		return false
	end
	-- Ideal public match: both sides in [min, max]
	local bothReady = countA >= minP and countB >= minP and countA <= maxP and countB <= maxP
	return bothReady or (countA + countB) >= 1 -- MVP: allow thin lobbies
end

return TeamConfig
