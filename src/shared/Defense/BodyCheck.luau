--!strict
--[[
	Cycle 6 item 1: lost and stuck zombie bodies (pure, no Roblox API).

	Lost: the engine deleted the parts (fell under FallenPartsDestroyHeight)
	or the body is below the floor limit. Taken out at once, never counted as
	a kill, put back in the queue once; a second loss just removes it.
	Stuck (campaign only): a live, non-wandering zombie that has not moved
	StuckMove studs in StuckSeconds, is not attacking and is not near a
	standing bear. Re-placed once, then removed.
]]

local BodyCheck = {}

-- Act 1 floors are at y 0; the defense sites too. Nothing walkable is lower.
BodyCheck.FloorY = -20
BodyCheck.StuckSeconds = 20
BodyCheck.StuckMove = 4
-- A zombie this close to a standing bear is fighting, not stuck.
BodyCheck.NearBear = 14
-- Seconds after a swing during which the zombie counts as attacking.
BodyCheck.AttackGrace = 3
-- How many times a body may be put back (lost or stuck) before removal.
BodyCheck.MaxReturns = 1

function BodyCheck.lost(
	hasRoot: boolean,
	hasHumanoid: boolean,
	inWorld: boolean,
	y: number
): boolean
	if not hasRoot or not hasHumanoid or not inWorld then
		return true
	end
	return y < BodyCheck.FloorY
end

-- What to do with a body that was lost or stuck `returns` times before.
function BodyCheck.afterLoss(returns: number): "requeue" | "remove"
	if returns < BodyCheck.MaxReturns then
		return "requeue"
	end
	return "remove"
end

export type Track = { x: number, z: number, since: number }

function BodyCheck.newTrack(x: number, z: number, now: number): Track
	return { x = x, z = z, since = now }
end

-- Moves the anchor when the body has walked StuckMove studs (in place).
function BodyCheck.move(track: Track, x: number, z: number, now: number)
	local dx, dz = x - track.x, z - track.z
	if dx * dx + dz * dz >= BodyCheck.StuckMove * BodyCheck.StuckMove then
		track.x = x
		track.z = z
		track.since = now
	end
end

-- Busy (attacking, near a bear, wandering, stunned, lured) resets the clock.
function BodyCheck.stuck(track: Track, now: number, busy: boolean): boolean
	if busy then
		track.since = now
		return false
	end
	return now - track.since >= BodyCheck.StuckSeconds
end

-- Cycle 6 B7: the Studio "perder" hooks take a body that is still in play
-- (alive, has a root, above the floor limit, not already thrown/cut),
-- so "perder" then "perder corte" lose two different bodies.
export type LossView = { alive: boolean, hasRoot: boolean, y: number, marked: boolean }
function BodyCheck.pickForLoss(list: { LossView }): number?
	for i, a in list do
		if a.alive and a.hasRoot and a.y >= BodyCheck.FloorY and not a.marked then
			return i
		end
	end
	return nil
end

-- Cycle 6 B17: a bear pressed against a wall stands closer than the agent
-- radius (2) to it, so a path to its exact position fails. Candidates:
-- the bear itself, then points Step studs away toward the zombie and to the
-- four sides (one of them is open floor). Pure (x, z pairs).
BodyCheck.PathStep = 2.6
function BodyCheck.pathTargets(tx: number, tz: number, fx: number, fz: number): { { number } }
	local out = { { tx, tz } }
	local dx, dz = fx - tx, fz - tz
	local len = math.sqrt(dx * dx + dz * dz)
	local s = BodyCheck.PathStep
	if len > 0.01 then
		table.insert(out, { tx + dx / len * s, tz + dz / len * s })
	end
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		table.insert(out, { tx + d[1] * s, tz + d[2] * s })
	end
	return out
end

function BodyCheck.attacking(nextSwing: number, swing: number, now: number): boolean
	return nextSwing > 0 and now - (nextSwing - swing) < BodyCheck.AttackGrace
end

return BodyCheck
