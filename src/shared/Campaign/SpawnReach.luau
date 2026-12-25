--!strict
--[[
	Which rooms may hold a zombie spawn (cycle 2, defect 6). Pure: the caller
	passes the Greybox and Act1Layout modules, so Lune can test it without
	Roblox requires.

	A spawn point is valid only if its room can be reached on foot from the
	chapter's rest room with the picked variants applied. Option 2 of a
	variant blocks its doorway (locked bathroom, tipped library tables), so a
	room whose only way in is that doorway is out. Rest rooms are never valid.
]]

local SpawnReach = {}

type Rect = { id: string, x0: number, z0: number, x1: number, z1: number, kind: string }
type Variant = { id: string, chapter: number, rect: string }

export type GreyboxLike = {
	reachable: (
		rects: { any },
		from: string,
		minWidth: number,
		closed: { [string]: boolean }?
	) -> { [string]: boolean },
	find: (rects: { any }, x: number, z: number) -> any,
}

export type LayoutLike = {
	Rects: { any },
	Variants: { any },
	RestRooms: { any },
}

-- The cantina rolling door (shut until the climax bar is full).
SpawnReach.Shutter = "PEnrolar"

-- Same minimum opening as the layout test: 6 studs (zombies path at radius 2).
SpawnReach.MinWidth = 6

local function startRoom(layout: LayoutLike, chapter: number): string?
	for _, r in layout.RestRooms do
		if r.chapter == chapter then
			return r.room
		end
	end
	return nil
end

-- picks: variant id -> chosen option (1 = open, 2 = blocked).
-- shut (cycle 7c item 2): doorways closed right now (the cantina rolling
-- door until the climax ends), so no zombie spawns where it cannot walk to
-- the bears.
function SpawnReach.rooms(
	greybox: GreyboxLike,
	layout: LayoutLike,
	chapter: number,
	picks: { [string]: number },
	shut: { [string]: boolean }?
): { [string]: boolean }
	local start = startRoom(layout, chapter)
	if not start then
		return {}
	end
	local closed: { [string]: boolean } = {}
	for id, on in shut or {} do
		if on then
			closed[id] = true
		end
	end
	for _, v in layout.Variants :: { Variant } do
		if picks[v.id] == 2 then
			closed[v.rect] = true
		end
	end
	local reach = greybox.reachable(layout.Rects, start, SpawnReach.MinWidth, closed)
	local out: { [string]: boolean } = {}
	for _, r in layout.Rects :: { Rect } do
		if reach[r.id] and r.kind ~= "descanso" then
			out[r.id] = true
		end
	end
	return out
end

-- Room id under a layout point, or "" when it is outside every room.
function SpawnReach.roomAt(greybox: GreyboxLike, layout: LayoutLike, x: number, z: number): string
	local r = greybox.find(layout.Rects, x, z)
	return if r then r.id else ""
end

return SpawnReach
