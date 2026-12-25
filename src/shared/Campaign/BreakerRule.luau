--!strict
--[[
	Cycle 6 item 4: a reason to move during the finale. In each wave one of
	three courtyard breakers trips (its lamp goes red) and must be switched
	back with the usual hold prompt. While it is out the wave's release clock
	pauses (fewer new bodies, the wave lasts longer), but:
	  - it never kills the run by itself (no damage, no timer that fails);
	  - it never blocks the end of a wave: when no body is alive the clock
	    runs anyway, and the breaker comes back by itself when the wave ends.
	Pure: positions in Act1Layout local coordinates, no DataModel.
]]

local BreakerRule = {}

export type Spot = { x: number, z: number, nx: number, nz: number }

-- Against the yard walls, off the wave lanes (Lune-checked).
BreakerRule.Spots = {
	{ x = 613, z = -20, nx = 1, nz = 0 }, -- west wall
	{ x = 647, z = -49, nx = 0, nz = 1 }, -- north wall, by the bins
	{ x = 731, z = -22, nx = -1, nz = 0 }, -- east wall, north of the back gate
} :: { Spot }

BreakerRule.Hold = 1.5 -- seconds on the prompt
BreakerRule.TripShare = 0.25 -- trips this far into the wave's release time
BreakerRule.TripMin = 8 -- never in the first seconds of a wave

-- Seconds into a wave when its breaker trips.
function BreakerRule.tripAt(clock: number): number
	return math.max(BreakerRule.TripMin, clock * BreakerRule.TripShare)
end

-- Which breaker trips in a wave: a different one each wave, from a random start.
function BreakerRule.pick(wave: number, start: number): number
	local n = #BreakerRule.Spots
	return ((start - 1 + wave - 1) % n) + 1
end

-- Does the wave's release clock advance this tick? Paused only while the
-- breaker is out AND at least one body is alive (never blocks the end).
function BreakerRule.clockRuns(out: boolean, alive: number): boolean
	return not out or alive <= 0
end

return BreakerRule
