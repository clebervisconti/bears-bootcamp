--!strict
--[[
	Picks where the varying objective things go (cycle 5 item 5: fuses,
	cantina key, fuel can). Pure, Lune-tested. Only spots whose room is
	reachable with the picked variants (SpawnReach.rooms) are used, so an
	objective is never placed behind a locked door. Different rooms first.
]]

local ObjectiveSpots = {}

export type Spot = { x: number, z: number, room: string }

-- rng(a, b) -> integer in [a, b]. Returns up to count spots (fewer only if
-- fewer reachable spots exist).
function ObjectiveSpots.pick(
	spots: { Spot },
	reachable: { [string]: boolean },
	count: number,
	rng: (number, number) -> number
): { Spot }
	local pool = {}
	for _, s in spots do
		if reachable[s.room] then
			table.insert(pool, s)
		end
	end
	local out: { Spot } = {}
	local usedRooms: { [string]: boolean } = {}
	-- First pass: one per room.
	while #out < count and #pool > 0 do
		local fresh = {}
		for i, s in pool do
			if not usedRooms[s.room] then
				table.insert(fresh, i)
			end
		end
		if #fresh == 0 then
			break
		end
		local i = fresh[rng(1, #fresh)]
		local s = table.remove(pool, i) :: Spot
		usedRooms[s.room] = true
		table.insert(out, s)
	end
	-- Then any left.
	while #out < count and #pool > 0 do
		table.insert(out, table.remove(pool, rng(1, #pool)) :: Spot)
	end
	return out
end

return ObjectiveSpots
