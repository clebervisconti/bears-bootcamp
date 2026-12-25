--!strict
--[[
	Pure greybox geometry. A map is a list of axis-aligned floor rectangles in
	local (x, z) studs. Every rectangle edge becomes a wall, except where it
	touches another rectangle: that shared stretch is an opening. Doorways are
	small 2-stud-deep rectangles between a corridor and a room.

	Used by Act1Builder (Roblox) and by the Lune tests (no DataModel here).
]]

export type Rect = {
	id: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	kind: string,
	chapter: number,
}

export type Segment = {
	rect: string,
	axis: "x" | "z", -- the segment runs along this axis
	fixed: number, -- the other coordinate
	a: number,
	b: number,
	startCorner: boolean,
	endCorner: boolean,
}

export type Opening = { a: string, b: string, width: number }

local Greybox = {}

local EPS = 1e-6

local function overlap(a0: number, a1: number, b0: number, b1: number): (number, number)
	return math.max(a0, b0), math.min(a1, b1)
end

local function same(a: number, b: number): boolean
	return math.abs(a - b) < EPS
end

-- Width of the shared edge between two rectangles (0 when they do not touch).
-- Indoor kinds get a ceiling at the wall top (cycle 3 finding 4: the camera
-- showed the night sky through roofless corridors and rooms). The patio, its
-- zombie entrances and the exit stay open-air.
local ROOFED = { descanso = true, corredor = true, sala = true, porta = true }

function Greybox.roofed(kind: string): boolean
	return ROOFED[kind] == true
end

function Greybox.shared(a: Rect, b: Rect): number
	if same(a.x1, b.x0) or same(b.x1, a.x0) then
		local lo, hi = overlap(a.z0, a.z1, b.z0, b.z1)
		return math.max(0, hi - lo)
	end
	if same(a.z1, b.z0) or same(b.z1, a.z0) then
		local lo, hi = overlap(a.x0, a.x1, b.x0, b.x1)
		return math.max(0, hi - lo)
	end
	return 0
end

-- Pairs of rectangles that overlap with positive area (a layout bug).
function Greybox.overlaps(rects: { Rect }): { { string } }
	local bad = {}
	for i = 1, #rects do
		for j = i + 1, #rects do
			local a, b = rects[i], rects[j]
			local x0, x1 = overlap(a.x0, a.x1, b.x0, b.x1)
			local z0, z1 = overlap(a.z0, a.z1, b.z0, b.z1)
			if x1 - x0 > EPS and z1 - z0 > EPS then
				table.insert(bad, { a.id, b.id })
			end
		end
	end
	return bad
end

local function subtract(spans: { { number } }, c0: number, c1: number): { { number } }
	local out = {}
	for _, span in spans do
		local s0, s1 = span[1], span[2]
		if c1 <= s0 + EPS or c0 >= s1 - EPS then
			table.insert(out, span)
		else
			if c0 > s0 + EPS then
				table.insert(out, { s0, c0 })
			end
			if c1 < s1 - EPS then
				table.insert(out, { c1, s1 })
			end
		end
	end
	return out
end

-- Wall segments for every rectangle edge, minus the stretches shared with neighbours.
function Greybox.walls(rects: { Rect }): { Segment }
	local segments: { Segment } = {}
	for _, r in rects do
		local edges = {
			{ axis = "x", fixed = r.z0, a = r.x0, b = r.x1, side = "n" },
			{ axis = "x", fixed = r.z1, a = r.x0, b = r.x1, side = "s" },
			{ axis = "z", fixed = r.x0, a = r.z0, b = r.z1, side = "w" },
			{ axis = "z", fixed = r.x1, a = r.z0, b = r.z1, side = "e" },
		}
		for _, edge in edges do
			local spans = { { edge.a, edge.b } }
			for _, s in rects do
				if s ~= r then
					local touches = (edge.side == "n" and same(s.z1, r.z0))
						or (edge.side == "s" and same(s.z0, r.z1))
						or (edge.side == "w" and same(s.x1, r.x0))
						or (edge.side == "e" and same(s.x0, r.x1))
					if touches then
						local c0, c1
						if edge.axis == "x" then
							c0, c1 = overlap(r.x0, r.x1, s.x0, s.x1)
						else
							c0, c1 = overlap(r.z0, r.z1, s.z0, s.z1)
						end
						if c1 - c0 > EPS then
							spans = subtract(spans, c0, c1)
						end
					end
				end
			end
			for _, span in spans do
				if span[2] - span[1] > EPS then
					table.insert(segments, {
						rect = r.id,
						axis = edge.axis :: any,
						fixed = edge.fixed,
						a = span[1],
						b = span[2],
						startCorner = same(span[1], edge.a),
						endCorner = same(span[2], edge.b),
					})
				end
			end
		end
	end
	return segments
end

-- Every opening between two rectangles, with its width.
function Greybox.openings(rects: { Rect }): { Opening }
	local list = {}
	for i = 1, #rects do
		for j = i + 1, #rects do
			local w = Greybox.shared(rects[i], rects[j])
			if w > EPS then
				table.insert(list, { a = rects[i].id, b = rects[j].id, width = w })
			end
		end
	end
	return list
end

-- Rectangles reachable from `from` through openings at least `minWidth` wide.
-- `closed` lists rectangle ids treated as walls (closed doors).
function Greybox.reachable(
	rects: { Rect },
	from: string,
	minWidth: number,
	closed: { [string]: boolean }?
): { [string]: boolean }
	local seen: { [string]: boolean } = { [from] = true }
	local queue = { from }
	local byId: { [string]: Rect } = {}
	for _, r in rects do
		byId[r.id] = r
	end
	while #queue > 0 do
		local id = table.remove(queue, 1) :: string
		local r = byId[id]
		if r then
			for _, s in rects do
				if not seen[s.id] and not (closed and closed[s.id]) then
					if Greybox.shared(r, s) >= minWidth then
						seen[s.id] = true
						table.insert(queue, s.id)
					end
				end
			end
		end
	end
	return seen
end

function Greybox.contains(r: Rect, x: number, z: number): boolean
	return x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1
end

function Greybox.find(rects: { Rect }, x: number, z: number): Rect?
	for _, r in rects do
		if Greybox.contains(r, x, z) then
			return r
		end
	end
	return nil
end

-- Walkable area of a chapter (rooms, corridors, yard; not rest rooms or doorways).
function Greybox.area(rects: { Rect }, chapter: number): number
	local sum = 0
	for _, r in rects do
		if r.chapter == chapter and r.kind ~= "descanso" and r.kind ~= "porta" then
			sum += (r.x1 - r.x0) * (r.z1 - r.z0)
		end
	end
	return sum
end

export type Marker = { x: number, z: number, distance: number }

-- Markers every `spacing` studs along a polyline route, starting at 0.
function Greybox.markers(route: { { number } }, spacing: number): { Marker }
	local out: { Marker } = {}
	local walked = 0
	local nextAt = 0
	for i = 1, #route - 1 do
		local ax, az = route[i][1], route[i][2]
		local bx, bz = route[i + 1][1], route[i + 1][2]
		local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		while nextAt <= walked + len + EPS do
			local t = if len > 0 then (nextAt - walked) / len else 0
			table.insert(out, { x = ax + (bx - ax) * t, z = az + (bz - az) * t, distance = nextAt })
			nextAt += spacing
		end
		walked += len
	end
	return out
end

return Greybox
