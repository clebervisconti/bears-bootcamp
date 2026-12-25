--!strict
--[[
	Cycle 6 item 1c (pure): invisible safety geometry for Act 1.

	- A collidable catch floor under the whole act (every rectangle plus
	  Margin studs), top at TopY, so a body pushed through a wall lands
	  instead of falling to FallenPartsDestroyHeight.
	- Thick invisible backing behind the walls of the spawn alcoves and the
	  cantina climax rooms (BackThick studs outside the 1-stud wall), never
	  overlapping another rectangle.
]]

local CatchGeometry = {}

CatchGeometry.Margin = 40
CatchGeometry.TopY = -2
CatchGeometry.Thick = 2
CatchGeometry.BackThick = 4
CatchGeometry.BackedKinds = { entrada = true } :: { [string]: boolean }
CatchGeometry.BackedRooms = { Cozinha = true, PatioInterno = true } :: { [string]: boolean }

export type RectLike = {
	id: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	kind: string,
}
export type SegLike = { rect: string, axis: string, fixed: number, a: number, b: number }
export type Box = { x0: number, z0: number, x1: number, z1: number }

function CatchGeometry.bounds(rects: { RectLike }): Box
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in rects do
		x0 = math.min(x0, r.x0)
		z0 = math.min(z0, r.z0)
		x1 = math.max(x1, r.x1)
		z1 = math.max(z1, r.z1)
	end
	local m = CatchGeometry.Margin
	return { x0 = x0 - m, z0 = z0 - m, x1 = x1 + m, z1 = z1 + m }
end

function CatchGeometry.backed(r: RectLike): boolean
	return CatchGeometry.BackedKinds[r.kind] == true or CatchGeometry.BackedRooms[r.id] == true
end

local function overlapArea(a: Box, b: RectLike): number
	local w = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
	local d = math.min(a.z1, b.z1) - math.max(a.z0, b.z0)
	if w <= 0.01 or d <= 0.01 then
		return 0
	end
	return w * d
end

-- Backing box outside one wall segment of `r`, or nil (not backed / would
-- overlap another rectangle).
function CatchGeometry.backing(seg: SegLike, r: RectLike, rects: { RectLike }): Box?
	if not CatchGeometry.backed(r) then
		return nil
	end
	local t = CatchGeometry.BackThick
	local box: Box
	if seg.axis == "x" then
		local out = if seg.fixed <= (r.z0 + r.z1) / 2 then -1 else 1
		local za, zb = seg.fixed + out * 0.5, seg.fixed + out * (0.5 + t)
		box = { x0 = seg.a, x1 = seg.b, z0 = math.min(za, zb), z1 = math.max(za, zb) }
	else
		local out = if seg.fixed <= (r.x0 + r.x1) / 2 then -1 else 1
		local xa, xb = seg.fixed + out * 0.5, seg.fixed + out * (0.5 + t)
		box = { z0 = seg.a, z1 = seg.b, x0 = math.min(xa, xb), x1 = math.max(xa, xb) }
	end
	for _, other in rects do
		if overlapArea(box, other) > 0 then
			return nil
		end
	end
	return box
end

return CatchGeometry
