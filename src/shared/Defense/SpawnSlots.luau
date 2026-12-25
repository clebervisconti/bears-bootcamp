--!strict
--[[
	Cycle 6 item 1c: every body of a batch gets its own free slot inside the
	spawn room (pure). Rigs placed on top of each other were pushed through
	thin alcove walls by physics. Candidates are grid points inside the room
	rectangle (inset from the walls), within Radius of the spawn point,
	nearest first; a slot is free when no other body stands within Spacing.
	No free slot -> nil, the caller waits a moment (stagger).
]]

local SpawnSlots = {}

SpawnSlots.Spacing = 3.5
-- Wall half thickness 0.5 + rig half width ~1.5 + a little air.
SpawnSlots.Inset = 2.2
SpawnSlots.Radius = 10
-- Seconds a queued body may wait for a slot before it takes the least crowded one.
SpawnSlots.MaxWait = 4

export type Area = { x0: number, z0: number, x1: number, z1: number }
export type XZ = { x: number, z: number }

function SpawnSlots.candidates(area: Area, cx: number, cz: number): { XZ }
	local x0, x1 = area.x0 + SpawnSlots.Inset, area.x1 - SpawnSlots.Inset
	local z0, z1 = area.z0 + SpawnSlots.Inset, area.z1 - SpawnSlots.Inset
	local list: { XZ } = {}
	if x1 < x0 or z1 < z0 then
		-- Too small for a grid: the middle of the room.
		table.insert(list, { x = (area.x0 + area.x1) / 2, z = (area.z0 + area.z1) / 2 })
		return list
	end
	local s = SpawnSlots.Spacing
	local nx = math.floor((x1 - x0) / s)
	local nz = math.floor((z1 - z0) / s)
	-- Centre the grid in the inset rectangle.
	local ox = x0 + ((x1 - x0) - nx * s) / 2
	local oz = z0 + ((z1 - z0) - nz * s) / 2
	local r2 = SpawnSlots.Radius * SpawnSlots.Radius
	for i = 0, nx do
		for j = 0, nz do
			local x, z = ox + i * s, oz + j * s
			local dx, dz = x - cx, z - cz
			if dx * dx + dz * dz <= r2 then
				table.insert(list, { x = x, z = z })
			end
		end
	end
	if #list == 0 then
		table.insert(list, { x = math.clamp(cx, x0, x1), z = math.clamp(cz, z0, z1) })
	end
	table.sort(list, function(a, b)
		local da = (a.x - cx) ^ 2 + (a.z - cz) ^ 2
		local db = (b.x - cx) ^ 2 + (b.z - cz) ^ 2
		if da == db then
			return a.x + a.z * 0.001 < b.x + b.z * 0.001
		end
		return da < db
	end)
	return list
end

local function clearance(c: XZ, occupied: { XZ }): number
	local best = math.huge
	for _, o in occupied do
		local d = math.sqrt((c.x - o.x) ^ 2 + (c.z - o.z) ^ 2)
		if d < best then
			best = d
		end
	end
	return best
end

-- First free candidate, or nil. With `force`, the least crowded one.
function SpawnSlots.pick(cands: { XZ }, occupied: { XZ }, force: boolean?): XZ?
	local best: XZ? = nil
	local bestGap = -1
	for _, c in cands do
		local gap = clearance(c, occupied)
		if gap >= SpawnSlots.Spacing then
			return c
		end
		if gap > bestGap then
			bestGap = gap
			best = c
		end
	end
	return if force then best else nil
end

return SpawnSlots
