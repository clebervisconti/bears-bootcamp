--!strict
--[[
	What one fall spends. PlayerState applies it; this module stays free of
	the DataModel so the rule can be checked without Studio.
]]

local LivesRule = {}

export type Outcome = "respawn" | "out"

-- Health reaching 0 spends one life. Lives still left mean a timed respawn.
-- Zero lives left means that bear is out.
function LivesRule.spend(lives: number): (number, Outcome)
	if lives ~= lives or lives <= 0 then
		return 0, "out"
	end
	local left = math.floor(lives) - 1
	if left > 0 then
		return left, "respawn"
	end
	return 0, "out"
end

return LivesRule
